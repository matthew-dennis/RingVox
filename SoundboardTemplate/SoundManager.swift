//
//  SoundManager.swift
//  SoundboardTemplate
//
//  This file manages loading and playing sound files using AVFoundation.
//
//  Playback model (matches what people expect from a media player):
//  - One sound plays at a time. Tapping a new sound stops the current one;
//    tapping the sound that's playing restarts it.
//  - Play/pause reflects the real state. When nothing is playing, play replays
//    the last sound.
//  - Loop is a repeat mode: it stays on until turned off, applies to whatever
//    sound plays, and never starts playback by itself.
//  - Interruptions (calls, Siri, alarms) and unplugging headphones pause
//    playback and update the controls.
//
//  All methods are called on the main thread (from SwiftUI); system
//  notifications are hopped onto the main queue before touching state.

import Foundation
import AVFoundation
import Combine

/// A manager class that handles loading and playing sound files.
/// Maintains a cache of loaded audio players and their URLs for efficient playback.
class SoundManager: NSObject, ObservableObject, AVAudioPlayerDelegate {
    /// Shared singleton instance of SoundManager.
    static let shared = SoundManager()

    /// Dictionary mapping sound indices to their AVAudioPlayer instances.
    /// Caches players to avoid reloading sounds on each play.
    private var audioPlayers: [Int: AVAudioPlayer] = [:]

    /// Dictionary mapping sound indices to their file URLs.
    /// Used to retrieve file URLs for saving and sharing operations.
    private var soundURLs: [Int: URL] = [:]

    /// The index of the current (or most recently played) sound.
    /// Play replays this sound when nothing is playing.
    @Published private(set) var mostRecentSoundIndex: Int?

    /// Whether a sound is audibly playing right now.
    @Published private(set) var isPlaying: Bool = false

    /// Whether the current sound is paused part-way through (resumable).
    @Published private(set) var isPaused: Bool = false

    /// Repeat mode. When on, every sound that plays loops until stopped
    /// or until repeat is turned off.
    @Published private(set) var isLooping: Bool = false

    /// Progress of the current sound (0.0 to 1.0).
    @Published private(set) var progress: Double = 0.0

    /// Timer for updating progress during playback.
    private var progressTimer: Timer?

    /// Whether the audio session has been activated. It's activated on first
    /// play rather than at launch, so opening the app doesn't stop the user's music.
    private var isSessionActive = false

    /// Whether playback was running when a system interruption began,
    /// so it can resume if the system says it should.
    private var wasPlayingBeforeInterruption = false

    /// The player for the current sound, if any.
    private var currentPlayer: AVAudioPlayer? {
        mostRecentSoundIndex.flatMap { audioPlayers[$0] }
    }

    /// Private initializer to enforce singleton pattern.
    private override init() {
        super.init()
        configureAudioSession()
        observeAudioSessionNotifications()
    }

    // MARK: - Loading

    /// Loads a sound file at the specified index and creates an AVAudioPlayer for it.
    /// Tries multiple methods to locate the sound file in the app bundle.
    /// - Parameter index: The index of the sound to load (1-based).
    func loadSound(at index: Int) {
        guard soundURLs[index] == nil else { return }

        var soundURL: URL?

        // Try loading from Sounds subdirectory first (most common location)
        soundURL = Bundle.main.url(forResource: "sound_\(index)", withExtension: "mp3", subdirectory: "Sounds")

        // If not found, try without subdirectory (root of bundle)
        if soundURL == nil {
            soundURL = Bundle.main.url(forResource: "sound_\(index)", withExtension: "mp3")
        }

        // If still not found, try with full path construction
        if soundURL == nil, let bundlePath = Bundle.main.resourcePath {
            let fullPath = "\(bundlePath)/Sounds/sound_\(index).mp3"
            if FileManager.default.fileExists(atPath: fullPath) {
                soundURL = URL(fileURLWithPath: fullPath)
            }
        }

        guard let url = soundURL else {
            print("Could not find sound file for sound_\(index).mp3")
            return
        }

        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.delegate = self
            // Buffers are prepared once the audio session is active (see activateSessionIfNeeded),
            // so loading at launch doesn't touch the audio hardware
            if isSessionActive {
                player.prepareToPlay()
            }
            audioPlayers[index] = player
            soundURLs[index] = url
            print("Successfully loaded sound \(index)")
        } catch {
            print("Error loading sound \(index): \(error.localizedDescription)")
        }
    }

    /// Loads multiple sound files in sequence.
    /// - Parameter count: The number of sounds to load (from 1 to count).
    func loadSounds(count: Int) {
        for index in 1...count {
            loadSound(at: index)
        }
    }

    /// Gets the file URL for a sound at the specified index.
    /// - Parameter index: The index of the sound (1-based).
    /// - Returns: The URL of the sound file, or nil if not loaded.
    func getSoundURL(at index: Int) -> URL? {
        soundURLs[index]
    }

    /// The name shown for a sound on its tile and in the control bar.
    /// Replace with real names when customizing the template.
    func soundName(at index: Int) -> String {
        "Sound \(index)"
    }

    // MARK: - Playback

    /// Tile tap behavior: tapping the sound that's playing stops it;
    /// tapping any other sound (or a paused/finished one) plays it from the start.
    func tapSound(at index: Int) {
        if index == mostRecentSoundIndex && isPlaying {
            stopAll()
        } else {
            playSound(at: index)
        }
    }

    /// Primary control-bar button:
    /// - playing → stop
    /// - paused (e.g. after a phone call) → resume
    /// - stopped or finished → replay the last sound
    func primaryAction() {
        if isPlaying {
            stopAll()
        } else {
            togglePause()
        }
    }

    /// Plays a sound from the beginning. Stops whatever sound was playing before,
    /// so only one sound plays at a time. Loops if repeat mode is on.
    /// - Parameter index: The index of the sound to play (1-based).
    func playSound(at index: Int) {
        loadSound(at: index) // no-op if already loaded
        guard let player = audioPlayers[index] else {
            print("⚠️ Sound \(index) could not be loaded or file not found")
            return
        }

        activateSessionIfNeeded()

        // One sound at a time: stop the previous one
        if let previous = currentPlayer, previous !== player {
            previous.stop()
            previous.currentTime = 0
        }

        player.stop()
        player.currentTime = 0
        player.numberOfLoops = isLooping ? -1 : 0
        player.play()

        mostRecentSoundIndex = index
        isPlaying = true
        isPaused = false
        startProgressTimer()
    }

    /// Play/pause button behavior:
    /// - playing → pause
    /// - paused → resume from the same position
    /// - stopped or finished → replay the last sound from the beginning
    func togglePause() {
        if isPlaying {
            pause()
        } else if isPaused, let player = currentPlayer {
            activateSessionIfNeeded()
            player.play()
            isPlaying = true
            isPaused = false
            startProgressTimer()
        } else if let index = mostRecentSoundIndex {
            playSound(at: index)
        }
    }

    /// Stops the current sound and rewinds it. Repeat mode stays as it is.
    func stopAll() {
        if let player = currentPlayer {
            player.stop()
            player.currentTime = 0
        }
        isPlaying = false
        isPaused = false
        progress = 0.0
        stopProgressTimer()
    }

    /// Turns repeat mode on or off. Applies to the current sound immediately
    /// (it finishes its current pass when turned off) and never starts playback.
    func toggleLooping() {
        isLooping.toggle()
        guard let player = currentPlayer else { return }
        let loops = isLooping ? -1 : 0
        if player.isPlaying {
            setNumberOfLoops(loops, on: player)
        } else {
            // Paused or stopped: takes effect when it next plays
            player.numberOfLoops = loops
        }
    }

    /// Pauses the current sound, keeping its position.
    private func pause() {
        currentPlayer?.pause()
        isPlaying = false
        isPaused = true
        stopProgressTimer()
    }

    /// Changes the loop count of a player that is currently playing.
    /// AVAudioPlayer doesn't reliably apply a numberOfLoops change made mid-playback,
    /// so pause, set it, and resume from the same position (no audible jump).
    private func setNumberOfLoops(_ loops: Int, on player: AVAudioPlayer) {
        let position = player.currentTime
        player.pause()
        player.numberOfLoops = loops
        player.currentTime = position
        player.play()
    }

    // MARK: - AVAudioPlayerDelegate

    /// Called when a sound reaches its end (never while looping).
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async {
            guard player === self.currentPlayer else { return }
            self.isPlaying = false
            self.isPaused = false
            self.progress = 0.0
            self.stopProgressTimer()
        }
    }

    // MARK: - Progress

    /// Starts the progress timer to update playback progress.
    private func startProgressTimer() {
        stopProgressTimer()
        let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self = self, let player = self.currentPlayer, player.duration > 0 else { return }
            self.progress = min(max(player.currentTime / player.duration, 0.0), 1.0)
        }
        // .common keeps the timer firing while the grid is being scrolled
        RunLoop.main.add(timer, forMode: .common)
        progressTimer = timer
    }

    /// Stops the progress timer.
    private func stopProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    // MARK: - Audio session

    /// Sets the category to playback so sounds play even when the device is silenced.
    /// Setting the category doesn't interrupt other apps; activating the session does,
    /// which is deferred until the first sound plays.
    private func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        } catch {
            print("Error configuring audio session: \(error.localizedDescription)")
        }
    }

    /// Activates the audio session on first play and prepares all players
    /// so later taps start with minimal latency.
    private func activateSessionIfNeeded() {
        guard !isSessionActive else { return }
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            isSessionActive = true
            for player in audioPlayers.values {
                player.prepareToPlay()
            }
        } catch {
            print("Error activating audio session: \(error.localizedDescription)")
        }
    }

    /// Listens for interruptions (calls, Siri, alarms) and route changes
    /// (headphones unplugged) so the controls always show the real state.
    private func observeAudioSessionNotifications() {
        let center = NotificationCenter.default
        let session = AVAudioSession.sharedInstance()
        center.addObserver(self, selector: #selector(handleInterruption(_:)),
                           name: AVAudioSession.interruptionNotification, object: session)
        center.addObserver(self, selector: #selector(handleRouteChange(_:)),
                           name: AVAudioSession.routeChangeNotification, object: session)
    }

    @objc private func handleInterruption(_ notification: Notification) {
        guard let info = notification.userInfo,
              let rawType = info[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: rawType) else { return }
        let rawOptions = info[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0

        DispatchQueue.main.async {
            switch type {
            case .began:
                // The system has already silenced playback; reflect it as paused
                self.wasPlayingBeforeInterruption = self.isPlaying
                if self.isPlaying {
                    self.pause()
                }
            case .ended:
                let options = AVAudioSession.InterruptionOptions(rawValue: rawOptions)
                if self.wasPlayingBeforeInterruption && options.contains(.shouldResume) {
                    self.togglePause() // resumes from the paused position
                }
                self.wasPlayingBeforeInterruption = false
            @unknown default:
                break
            }
        }
    }

    @objc private func handleRouteChange(_ notification: Notification) {
        guard let info = notification.userInfo,
              let rawReason = info[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let reason = AVAudioSession.RouteChangeReason(rawValue: rawReason) else { return }

        // Headphones (or another output) removed: pause instead of
        // continuing out of the speaker, as other iOS players do
        if reason == .oldDeviceUnavailable {
            DispatchQueue.main.async {
                if self.isPlaying {
                    self.pause()
                }
            }
        }
    }
}
