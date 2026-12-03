//
//  MySoundsView.swift
//  RingVox
//
//  The user's saved ringtones: play, set as ringtone, rename, edit (reopen
//  in Style and save a new version) and delete. Swipe left or long-press a
//  ringtone for its actions.

import SwiftUI

struct MySoundsView: View {
    @State private var player = PreviewPlayer()
    @State private var playingID: UUID?
    @State private var shareItem: ShareableURL?
    @State private var renaming: SavedSound?
    @State private var renameText = ""
    @State private var editingDraft: RingtoneDraft?
    @State private var showEditor = false
    @State private var errorText: String?
    /// The ringtone waiting for "Delete?" to be confirmed.
    @State private var pendingDelete: SavedSound?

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
                            // A full swipe triggers Delete, which always asks first
                            // (like Messages)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button {
                                    pendingDelete = sound
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                .tint(.red)
                                if sound.isEditable {
                                    Button {
                                        edit(sound)
                                    } label: {
                                        Label("Edit", systemImage: "slider.horizontal.3")
                                    }
                                    .tint(.blue)
                                }
                                Button {
                                    startRenaming(sound)
                                } label: {
                                    Label("Rename", systemImage: "pencil")
                                }
                                .tint(.gray)
                            }
                            .contextMenu {
                                Button {
                                    player.stop()
                                    shareItem = ShareableURL(url: sound.url)
                                } label: {
                                    Label("Set as ringtone", systemImage: "bell")
                                }
                                Button {
                                    startRenaming(sound)
                                } label: {
                                    Label("Rename", systemImage: "pencil")
                                }
                                if sound.isEditable {
                                    Button {
                                        edit(sound)
                                    } label: {
                                        Label("Edit", systemImage: "slider.horizontal.3")
                                    }
                                }
                                Button(role: .destructive) {
                                    pendingDelete = sound
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                .tint(.red)
                            }
                    }
                }
            }
        }
        .sheet(item: $shareItem) { item in
            ShareSheet(activityItems: [item.url])
        }
        .alert("Rename", isPresented: Binding(get: { renaming != nil },
                                              set: { if !$0 { renaming = nil } })) {
            TextField("Name", text: $renameText)
            Button("Save") { finishRenaming() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The new name also shows in Settings → Sounds & Haptics after you set it again.")
        }
        .confirmationDialog("Delete “\(pendingDelete?.title ?? "")”?",
                            isPresented: Binding(get: { pendingDelete != nil },
                                                 set: { if !$0 { pendingDelete = nil } }),
                            titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let sound = pendingDelete { delete(sound) }
                pendingDelete = nil
            }
            Button("Cancel", role: .cancel) { pendingDelete = nil }
        } message: {
            Text("It's removed from RingVox. A ringtone you already set in Settings isn't affected.")
        }
        .alert("Something went wrong",
               isPresented: Binding(get: { errorText != nil }, set: { if !$0 { errorText = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorText ?? "")
        }
        .navigationDestination(isPresented: $showEditor) {
            if let editingDraft {
                StyleView(draft: editingDraft,
                          onMakeAnother: { showEditor = false },
                          finishTitle: "Back to My Sounds",
                          finishIcon: "music.note.list")
            }
        }
        .onChange(of: player.isPlaying) { _, isPlaying in
            if !isPlaying { playingID = nil }
        }
        .onDisappear { player.stop() }
    }

    private func delete(_ sound: SavedSound) {
        if playingID == sound.id { player.stop() }
        library.delete(sound)
    }

    private func startRenaming(_ sound: SavedSound) {
        player.stop()
        renameText = sound.title
        renaming = sound
    }

    private func finishRenaming() {
        guard let sound = renaming else { return }
        do {
            try library.rename(sound, to: renameText)
        } catch {
            errorText = "Couldn't rename it. Try a different name."
        }
        renaming = nil
    }

    private func edit(_ sound: SavedSound) {
        player.stop()
        guard let draft = RingtoneDraft.editing(sound) else {
            errorText = "This ringtone can't be edited."
            return
        }
        editingDraft = draft
        showEditor = true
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
