//
//  SoundLibrary.swift
//  RingVox
//
//  The user's saved ringtones ("My Sounds"): audio files in Documents/My Sounds
//  plus a small JSON index with what each one is.

import Foundation
import Observation
import AVFoundation

/// How a saved sound was made, so it can be reopened in Style and changed.
nonisolated struct SoundRecipe: Codable, Hashable, Sendable {
    enum Kind: String, Codable, Sendable { case announcer, recording, imported }
    var kind: Kind
    /// The spoken phrase (announcer) or the sound's name (recording/import).
    var phrase: String
    /// System voice identifier (announcer only).
    var voiceID: String?
    /// The trimmed audio before effects (recording/import only), in My Sounds/Sources.
    var sourceFileName: String?
    var effect: String
    var hasTone: Bool
}

/// One saved ringtone.
nonisolated struct SavedSound: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    var title: String
    var fileName: String
    let createdAt: Date
    let voiceName: String
    /// `VoiceEffect` raw value.
    let effect: String
    let hasTone: Bool
    let duration: Double
    /// Missing for sounds saved before editing existed; those can't be edited.
    var recipe: SoundRecipe?

    var url: URL { SoundLibrary.folder.appendingPathComponent(fileName) }

    var sourceURL: URL? {
        recipe?.sourceFileName.map { SoundLibrary.sourcesFolder.appendingPathComponent($0) }
    }

    /// Whether everything needed to reopen it in Style is still there.
    var isEditable: Bool {
        guard let recipe else { return false }
        if recipe.kind == .announcer { return recipe.voiceID != nil }
        return sourceURL.map { FileManager.default.fileExists(atPath: $0.path) } ?? false
    }
    var voiceEffect: VoiceEffect { VoiceEffect(rawValue: effect) ?? .none }

    /// e.g. "Samantha · Robot · Chime · 2.8 s"
    var summary: String {
        [voiceName, effect, hasTone ? "Chime" : nil, String(format: "%.1f s", duration)]
            .compactMap { $0 }
            .joined(separator: " · ")
    }
}

@Observable
final class SoundLibrary {
    static let shared = SoundLibrary()

    /// Newest first.
    private(set) var sounds: [SavedSound] = []

    nonisolated static var folder: URL {
        URL.documentsDirectory.appendingPathComponent("My Sounds", isDirectory: true)
    }
    /// Trimmed source audio for recordings and imports (for editing later).
    nonisolated static var sourcesFolder: URL {
        folder.appendingPathComponent("Sources", isDirectory: true)
    }
    private static var indexURL: URL { folder.appendingPathComponent("sounds.json") }

    private init() {
        load()
    }

    /// Copies a rendered file into My Sounds under a readable, unique name
    /// (the name shows up in Settings → Ringtone) and records it.
    @discardableResult
    func add(fileAt source: URL, title: String, voiceName: String,
             effect: VoiceEffect, hasTone: Bool, duration: Double,
             recipe: SoundRecipe? = nil) throws -> SavedSound {
        try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        let fileName = uniqueFileName(for: title)
        try FileManager.default.copyItem(at: source, to: Self.folder.appendingPathComponent(fileName))
        // Show the same name as the file (e.g. "Mom is calling 2" for a second one)
        let sound = SavedSound(id: UUID(), title: Self.title(of: fileName), fileName: fileName, createdAt: .now,
                               voiceName: voiceName, effect: effect.rawValue, hasTone: hasTone,
                               duration: duration, recipe: recipe)
        sounds.insert(sound, at: 0)
        persist()
        return sound
    }

    /// Renames a sound and its file (the file name is what the share sheet and
    /// Settings → Ringtone show).
    func rename(_ sound: SavedSound, to newTitle: String) throws {
        let title = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, let index = sounds.firstIndex(where: { $0.id == sound.id }) else { return }
        var updated = sounds[index]
        let newFileName = uniqueFileName(for: title, ignoring: updated.fileName)
        if newFileName != updated.fileName {
            try FileManager.default.moveItem(at: updated.url,
                                             to: Self.folder.appendingPathComponent(newFileName))
            updated.fileName = newFileName
        }
        updated.title = Self.title(of: updated.fileName)
        sounds[index] = updated
        persist()
    }

    /// Saves the kept part of a recording or import (before effects) so the
    /// sound can be edited later. Returns the file name in Sources.
    func saveSource(from url: URL, start: Double, end: Double) -> String? {
        guard let buffer = RecordingLoader.load(url, start: start, end: end) else { return nil }
        let fileName = "\(UUID().uuidString).m4a"
        let destination = Self.sourcesFolder.appendingPathComponent(fileName)
        do {
            try FileManager.default.createDirectory(at: Self.sourcesFolder, withIntermediateDirectories: true)
            // Let the encoder pick a bit rate that suits the sample rate (a fixed
            // rate fails for low-rate files, e.g. 22 kHz)
            let settings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: buffer.format.sampleRate,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]
            let file = try AVAudioFile(forWriting: destination, settings: settings,
                                       commonFormat: .pcmFormatFloat32, interleaved: false)
            try file.write(from: buffer)
            file.close()
            guard RecordingLoader.duration(of: destination) > 0 else {
                try? FileManager.default.removeItem(at: destination)
                return nil
            }
            return fileName
        } catch {
            try? FileManager.default.removeItem(at: destination)
            print("⚠️ SoundLibrary: couldn't save the source audio - \(error.localizedDescription)")
            return nil
        }
    }

    func delete(_ sound: SavedSound) {
        try? FileManager.default.removeItem(at: sound.url)
        if let source = sound.sourceURL { try? FileManager.default.removeItem(at: source) }
        sounds.removeAll { $0.id == sound.id }
        persist()
    }

    // MARK: - Storage

    private static func title(of fileName: String) -> String {
        (fileName as NSString).deletingPathExtension
    }

    private func uniqueFileName(for title: String, ignoring current: String? = nil) -> String {
        let cleaned = title
            .components(separatedBy: CharacterSet(charactersIn: "/\\:?%*|\"<>"))
            .joined()
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .prefix(40)
        let base = cleaned.isEmpty ? "RingVox" : String(cleaned)
        var name = "\(base).m4a"
        var number = 2
        while name != current,
              FileManager.default.fileExists(atPath: Self.folder.appendingPathComponent(name).path) {
            name = "\(base) \(number).m4a"
            number += 1
        }
        return name
    }

    private func load() {
        guard let data = try? Data(contentsOf: Self.indexURL),
              let decoded = try? JSONDecoder().decode([SavedSound].self, from: data) else { return }
        // Skip entries whose file has gone missing
        sounds = decoded.filter { FileManager.default.fileExists(atPath: $0.url.path) }
    }

    private func persist() {
        do {
            try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(sounds)
            try data.write(to: Self.indexURL, options: .atomic)
        } catch {
            print("⚠️ SoundLibrary: couldn't save the index - \(error.localizedDescription)")
        }
    }
}
