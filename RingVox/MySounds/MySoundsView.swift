//
//  MySoundsView.swift
//  RingVox
//
//  The user's saved ringtones: play, set as ringtone, swipe to delete.
//  (Rename and edit come later.)

import SwiftUI

struct MySoundsView: View {
    @State private var player = PreviewPlayer()
    @State private var playingID: UUID?
    @State private var shareItem: ShareableURL?

    private var library: SoundLibrary { .shared }

    var body: some View {
        Group {
            if library.sounds.isEmpty {
                ContentUnavailableView(
                    "No sounds yet",
                    systemImage: "music.note.list",
                    description: Text("Ringtones you make in Create appear here.")
                )
            } else {
                List {
                    ForEach(library.sounds) { sound in
                        row(for: sound)
                    }
                    .onDelete { offsets in
                        for index in offsets {
                            let sound = library.sounds[index]
                            if playingID == sound.id { player.stop() }
                            library.delete(sound)
                        }
                    }
                }
            }
        }
        .sheet(item: $shareItem) { item in
            ShareSheet(activityItems: [item.url])
        }
        .onChange(of: player.isPlaying) { _, isPlaying in
            if !isPlaying { playingID = nil }
        }
        .onDisappear { player.stop() }
    }

    private func row(for sound: SavedSound) -> some View {
        let isPlaying = playingID == sound.id && player.isPlaying
        let color = Color(sound.voiceEffect.colorName)
        return HStack(spacing: 12) {
            Button {
                if isPlaying {
                    player.stop()
                } else {
                    try? player.play(sound.url)
                    playingID = sound.id
                }
            } label: {
                ZStack {
                    Circle().fill(color)
                    Image(systemName: isPlaying ? "stop.fill" : "play.fill")
                        .font(.footnote)
                        .foregroundStyle(Color("AccentForeground"))
                }
                .frame(width: 36, height: 36)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isPlaying ? "Stop \(sound.title)" : "Play \(sound.title)")

            VStack(alignment: .leading, spacing: 2) {
                Text(sound.title)
                    .lineLimit(1)
                Text(sound.summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button {
                player.stop()
                shareItem = ShareableURL(url: sound.url)
            } label: {
                Image(systemName: "bell")
                    .font(.title3)
                    .foregroundStyle(.tint)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Set \(sound.title) as ringtone")
        }
    }
}

#Preview {
    NavigationStack {
        MySoundsView()
            .navigationTitle("My Sounds")
    }
    .tint(Color("AccentColor"))
}
