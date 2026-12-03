//
//  PreviewPlayer.swift
//  RingVox
//
//  Plays one ringtone preview at a time.

import AVFoundation
import Observation

@Observable
final class PreviewPlayer: NSObject, AVAudioPlayerDelegate {
    private(set) var isPlaying = false
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var stopTask: Task<Void, Never>?

    /// Sets up the audio session for playing previews (also used before speaking
    /// voice samples). Plays even when the Ring/Silent switch is on silent.
    static func activatePlaybackSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default)
        try? session.setActive(true)
    }

    func play(_ url: URL) throws {
        stop()
        Self.activatePlaybackSession()
        let newPlayer = try AVAudioPlayer(contentsOf: url)
        newPlayer.delegate = self
        newPlayer.play()
        player = newPlayer
        isPlaying = true
    }

    /// Plays only `start…end` seconds of a file (e.g. the trimmed part).
    func play(_ url: URL, from start: Double, to end: Double) throws {
        try play(url)
        guard let player else { return }
        player.currentTime = start
        let length = max(0, end - start)
        stopTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(length))
            guard !Task.isCancelled else { return }
            self?.stop()
        }
    }

    /// The current playback position in seconds.
    var currentTime: Double { player?.currentTime ?? 0 }

    /// How far through the current preview, 0…1 (read it from a TimelineView).
    var progress: Double {
        guard let player, player.duration > 0 else { return 0 }
        return min(player.currentTime / player.duration, 1)
    }

    func stop() {
        stopTask?.cancel()
        stopTask = nil
        player?.stop()
        player = nil
        isPlaying = false
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.isPlaying = false
        }
    }
}
