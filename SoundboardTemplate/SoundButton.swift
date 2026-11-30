//
//  SoundButton.swift
//  SoundboardTemplate
//
//  This file contains the individual sound button component used in the soundboard grid.

import SwiftUI

/// A button component that represents a single sound in the soundboard.
/// Shows the sound's name, highlights itself with a progress fill while it plays,
/// and provides actions for saving, sharing, and setting as ringtone.
struct SoundButton: View {
    /// The index/number of this sound button (1-based).
    let index: Int

    /// The name shown on the tile.
    let name: String

    /// Whether this tile's sound is the one currently playing.
    let isPlaying: Bool

    /// Playback progress of this tile's sound (0.0 to 1.0); only used while playing.
    let progress: Double

    /// Whether repeat mode is on (shown as a badge on the playing tile).
    let isLooping: Bool

    /// Callback closure executed when the tile is tapped (plays, or stops if already playing).
    let onTap: () -> Void

    /// Callback closure executed when "Save sound" is selected from the context menu.
    let onSave: () -> Void

    /// Callback closure executed when "Share" is selected from the context menu.
    let onShare: () -> Void

    /// Callback closure executed when "Set as ringtone" is selected from the context menu.
    let onSetAsRingtone: () -> Void

    @Environment(\.colorScheme) var colorScheme

    /// Incremented on each tap to trigger haptic feedback.
    @State private var tapCount = 0

    private var borderColor: Color {
        colorScheme == .dark ? Color.black : Color(white: 0.8)
    }

    var body: some View {
        Button {
            tapCount += 1
            onTap()
        } label: {
            ZStack(alignment: .bottom) {
                // Tile background; darker while playing so the progress fill stands out
                Color.blue
                    .brightness(isPlaying ? -0.15 : 0)
                    .aspectRatio(1, contentMode: .fit)

                // Progress fill sweeps left to right across the playing tile
                if isPlaying {
                    GeometryReader { geometry in
                        Color.white.opacity(0.22)
                            .frame(width: geometry.size.width * progress)
                    }
                }

                Text(name)
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.bottom, 8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .aspectRatio(1, contentMode: .fit)
            // Playing badge in the top corner: repeat icon when looping, speaker otherwise
            .overlay(alignment: .topTrailing) {
                if isPlaying {
                    Image(systemName: isLooping ? "repeat" : "speaker.wave.2.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                        .padding(8)
                }
            }
            .overlay(
                Rectangle()
                    .stroke(borderColor, lineWidth: 1)
            )
            // Accent ring marks the playing tile
            .overlay(
                Rectangle()
                    .strokeBorder(Color.white, lineWidth: isPlaying ? 3 : 0)
            )
        }
        .buttonStyle(SoundTileButtonStyle())
        .sensoryFeedback(.impact(weight: .light), trigger: tapCount)
        .accessibilityLabel(name)
        .accessibilityValue(isPlaying ? (isLooping ? "Playing, repeating" : "Playing") : "")
        .accessibilityHint(isPlaying ? "Double-tap to stop" : "Double-tap to play")
        // Context menu (long press) with additional options
        .contextMenu {
            // Save sound option
            Button(action: onSave) {
                Label("Save sound", systemImage: "square.and.arrow.down")
            }

            // Share sound option
            Button(action: onShare) {
                Label("Share", systemImage: "square.and.arrow.up")
            }

            // Set as ringtone option
            Button(action: onSetAsRingtone) {
                Label("Set as ringtone", systemImage: "bell.fill")
            }
        }
    }
}

/// Quick press-down feedback so taps feel responsive.
private struct SoundTileButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .brightness(configuration.isPressed ? -0.08 : 0)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}
