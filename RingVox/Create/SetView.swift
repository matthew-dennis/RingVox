//
//  SetView.swift
//  RingVox
//
//  Create, step 3 of 3: the ringtone is saved to My Sounds as soon as this
//  screen opens; from here it's set as a ringtone, saved to Files, sent, or
//  the user starts another one.

import SwiftUI
import AVFoundation

struct SetView: View {
    let draft: RingtoneDraft
    let rendered: RenderedRingtone
    /// Returns to Write with a fresh draft (or, when editing, back to My Sounds).
    let onMakeAnother: () -> Void
    var finishTitle = "Make another"
    var finishIcon = "plus.circle"

    @State private var saved: SavedSound?
    @State private var saveError: String?
    @State private var player = PreviewPlayer()
    @State private var peaks: [Float] = []
    @State private var shareItem: ShareableURL?
    @State private var exportItem: ShareableURL?

    /// The saved copy (nicely named) once saved; the rendered file until then.
    private var fileURL: URL { saved?.url ?? rendered.url }
    private var effectColor: Color { Color(draft.effect.colorName) }

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    if let saveError {
                        Label(saveError, systemImage: "exclamationmark.circle")
                            .font(.subheadline)
                            .foregroundStyle(.orange)
                    } else {
                        Label("Saved to My Sounds", systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.green)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("“\(draft.phrase)”")
                            .font(.title3.weight(.semibold))
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 12) {
                        Button {
                            if player.isPlaying { player.stop() } else { try? player.play(fileURL) }
                        } label: {
                            ZStack {
                                Circle().fill(effectColor)
                                Image(systemName: player.isPlaying ? "stop.fill" : "play.fill")
                                    .foregroundStyle(Color("AccentForeground"))
                            }
                            .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(player.isPlaying ? "Stop" : "Play")

                        PlaybackWaveform(peaks: peaks, player: player, color: effectColor)
                            .frame(height: 44)
                        .accessibilityHidden(true)
                    }
                }
                .padding(.vertical, 4)
            }

            Section {
                Button {
                    player.stop()
                    exportItem = ShareableURL(url: fileURL)
                } label: {
                    Label("Save to Files", systemImage: "folder")
                }
                Button {
                    player.stop()
                    shareItem = ShareableURL(url: fileURL)
                } label: {
                    Label("Send to a friend", systemImage: "paperplane")
                }
            } footer: {
                Text("If Use as Ringtone doesn't appear, save it to Files, then open it in the Files app and choose Share → Use as Ringtone.")
            }

            Section {
                Button {
                    player.stop()
                    onMakeAnother()
                } label: {
                    Label(finishTitle, systemImage: finishIcon)
                }
            }
        }
        .navigationTitle("Set")
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: 8) {
                Text("In the share sheet, tap **Use as Ringtone**.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button {
                    player.stop()
                    shareItem = ShareableURL(url: fileURL)
                } label: {
                    Label("Set as ringtone", systemImage: "bell")
                        .font(.headline)
                        .foregroundStyle(Color("AccentForeground"))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
        .sheet(item: $shareItem) { item in
            ShareSheet(activityItems: [item.url])
        }
        .sheet(item: $exportItem) { item in
            FileExporter(url: item.url)
        }
        .task {
            let url = saveIfNeeded()
            peaks = WaveformSampler.peaks(of: url, count: 48)
        }
        .onDisappear { player.stop() }
    }

    private var subtitle: String {
        var parts: [String] = []
        parts.append(draft.voiceLabel)
        parts.append(draft.effect.rawValue)
        parts.append(draft.includeTone ? "Chime" : "No tone")
        parts.append(String(format: "%.1f s", rendered.duration))
        return parts.joined(separator: " · ")
    }

    /// Saves once per set of choices (coming back here without changes
    /// doesn't make a duplicate). Returns the file to use from now on.
    private func saveIfNeeded() -> URL {
        let library = SoundLibrary.shared
        if draft.savedSignature == draft.signature,
           let existing = library.sounds.first(where: { $0.id == draft.savedSoundID }) {
            saved = existing
            return existing.url
        }
        do {
            let sound = try library.add(fileAt: rendered.url, title: draft.saveTitle,
                                        voiceName: draft.voiceLabel,
                                        effect: draft.effect, hasTone: draft.includeTone,
                                        duration: rendered.duration,
                                        recipe: draft.makeRecipe(library: library))
            saved = sound
            draft.savedSignature = draft.signature
            draft.savedSoundID = sound.id
            saveError = nil
            return sound.url
        } catch {
            saveError = "Couldn't save to My Sounds. You can still set it as your ringtone."
            return rendered.url
        }
    }
}
