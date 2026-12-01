//
//  SoundLibrary.swift
//  RingVox
//
//  The user's saved ringtones ("My Sounds"): audio files in Documents/My Sounds
//  plus a small JSON index with what each one is.

import Foundation
import Observation

/// One saved ringtone.
nonisolated struct SavedSound: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    var title: String
    let fileName: String
    let createdAt: Date
    let voiceName: String
    /// `VoiceEffect` raw value.
    let effect: String
    let hasTone: Bool
    let duration: Double

    var url: URL { SoundLibrary.folder.appendingPathComponent(fileName) }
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
    private static var indexURL: URL { folder.appendingPathComponent("sounds.json") }

    private init() {
        load()
    }

    /// Copies a rendered file into My Sounds under a readable, unique name
    /// (the name shows up in Settings → Ringtone) and records it.
    @discardableResult
    func add(fileAt source: URL, title: String, voiceName: String,
             effect: VoiceEffect, hasTone: Bool, duration: Double) throws -> SavedSound {
        try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        let fileName = uniqueFileName(for: title)
        try FileManager.default.copyItem(at: source, to: Self.folder.appendingPathComponent(fileName))
        let sound = SavedSound(id: UUID(), title: title, fileName: fileName, createdAt: .now,
                               voiceName: voiceName, effect: effect.rawValue, hasTone: hasTone,
                               duration: duration)
        sounds.insert(sound, at: 0)
        persist()
        return sound
    }

    func delete(_ sound: SavedSound) {
        try? FileManager.default.removeItem(at: sound.url)
        sounds.removeAll { $0.id == sound.id }
        persist()
    }

    // MARK: - Storage

    private func uniqueFileName(for title: String) -> String {
        let cleaned = title
            .components(separatedBy: CharacterSet(charactersIn: "/\\:?%*|\"<>"))
            .joined()
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .prefix(40)
        let base = cleaned.isEmpty ? "RingVox" : String(cleaned)
        var name = "\(base).m4a"
        var number = 2
        while FileManager.default.fileExists(atPath: Self.folder.appendingPathComponent(name).path) {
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
