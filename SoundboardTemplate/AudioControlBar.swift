//
//  AudioControlBar.swift
//  SoundboardTemplate
//
//  Created by Matthew Dennis on 12/26/25.
//
//  This file contains the audio control bar: a stop/play button, what's playing,
//  and the repeat toggle. Sized for short soundboard clips rather than long tracks.

import SwiftUI

/// An audio control bar with a primary stop/play button, a now-playing label
/// with progress, and a repeat-mode toggle.
struct AudioControlBar: View {
    /// Sound manager that handles loading and playing sounds.
    @ObservedObject private var soundManager = SoundManager.shared

    /// Primary button icon: stop while playing, play to resume or replay otherwise.
    private var primaryIcon: String {
        soundManager.isPlaying ? "stop.fill" : "play.fill"
    }

    private var primaryLabel: String {
        if soundManager.isPlaying { return "Stop" }
        return soundManager.isPaused ? "Resume" : "Replay"
    }

    /// Status line under the sound name.
    private var statusText: String {
        if soundManager.isPlaying {
            return soundManager.isLooping ? "Repeating" : "Playing"
        }
        if soundManager.isPaused { return "Paused" }
        return "Tap ▶ to replay"
    }

    var body: some View {
        HStack(spacing: 12) {
            // Primary button: stop while playing; resume when paused; replay when finished
            Button(action: {
                soundManager.primaryAction()
            }) {
                Image(systemName: primaryIcon)
                    .font(.title3)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.gray.opacity(0.15)))
            }
            .buttonStyle(PlainButtonStyle())
            .foregroundStyle(soundManager.mostRecentSoundIndex == nil ? Color.secondary.opacity(0.4) : Color.primary)
            .disabled(soundManager.mostRecentSoundIndex == nil)
            .accessibilityLabel(primaryLabel)

            // Now playing: sound name, status and progress
            VStack(alignment: .leading, spacing: 4) {
                if let index = soundManager.mostRecentSoundIndex {
                    Text(soundManager.soundName(at: index))
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Text(statusText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                } else {
                    Text("Tap a sound to play it")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                // Progress track (empty when nothing is playing or paused)
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.gray.opacity(0.25))
                        Capsule()
                            .fill(Color.blue)
                            .frame(width: geometry.size.width * CGFloat(soundManager.progress))
                    }
                }
                .frame(height: 3)
                .opacity(soundManager.isPlaying || soundManager.isPaused ? 1 : 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)

            // Repeat mode toggle: always available, never starts playback by itself
            Button(action: {
                soundManager.toggleLooping()
            }) {
                Image(systemName: "repeat")
                    .font(.title3.weight(.semibold))
                    .foregroundColor(soundManager.isLooping ? .white : .secondary)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(soundManager.isLooping ? Color.blue : Color.gray.opacity(0.15))
                    )
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityLabel("Repeat")
            .accessibilityAddTraits(soundManager.isLooping ? .isSelected : [])
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color(.systemBackground))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color(.separator))
                .frame(height: 0.5)
        }
    }
}

#Preview {
    VStack {
        Spacer()
        AudioControlBar()
    }
    .background(Color(.systemGroupedBackground))
}
