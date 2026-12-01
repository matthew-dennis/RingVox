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

    func stop() {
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
