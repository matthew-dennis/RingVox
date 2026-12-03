//
//  RingtoneDraft.swift
//  RingVox
//
//  The ringtone being made, shared by the Write → Style → Set screens.

import AVFoundation
import Observation

/// A ready-made phrase with a slot for the caller's name.
struct PhraseTemplate: Identifiable, Hashable {
    let id: String
    /// The phrase with "{name}" where the name goes.
    let pattern: String

    func phrase(for name: String) -> String {
        pattern.replacingOccurrences(of: "{name}", with: name)
    }

    static let all: [PhraseTemplate] = [
        PhraseTemplate(id: "calling", pattern: "{name} is calling"),
        PhraseTemplate(id: "pickUp", pattern: "{name}, pick up!"),
        PhraseTemplate(id: "incoming", pattern: "Incoming call from {name}"),
        PhraseTemplate(id: "answer", pattern: "It's {name}! Answer the phone!"),
        PhraseTemplate(id: "boss", pattern: "Boss alert: {name}")
    ]
}

@Observable
final class RingtoneDraft {
    /// Longest name accepted (keeps phrases short enough for a ringtone).
    static let maxNameLength = 30

    /// Where the sound comes from: a system voice reading the phrase, the
    /// user's own recording, or an imported audio file.
    enum Source { case announcer, recording, imported }
    var source: Source = .announcer

    /// Recordings and imports both start from an audio file that gets trimmed.
    var usesAudioFile: Bool { source != .announcer }

    // Recording or imported file (usesAudioFile)
    var recordingURL: URL?
    /// Length of the whole recording, in seconds.
    var recordingDuration: Double = 0
    /// The kept part of the recording, in seconds.
    var trimStart: Double = 0
    var trimEnd: Double = 0
    var recordingTitle = ""

    var name = ""
    /// The chosen template; nil means the user writes their own phrase.
    var template: PhraseTemplate? = PhraseTemplate.all.first
    var customText = ""
    var voiceID: String?
    var effect: VoiceEffect = .none
    var includeTone = true

    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var trimmedCustomText: String { customText.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// What the voice will say, or the recording's name; also the saved
    /// sound's title and file name.
    var phrase: String {
        if usesAudioFile {
            let title = recordingTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            return title.isEmpty ? "My recording" : title
        }
        if let template { return template.phrase(for: trimmedName) }
        return trimmedCustomText
    }

    /// Who's speaking, e.g. "Samantha" or "Your voice".
    var voiceLabel: String {
        switch source {
        case .announcer: return voice?.name ?? ""
        case .recording: return "Your voice"
        case .imported: return "Imported"
        }
    }

    var voice: AVSpeechSynthesisVoice? {
        voiceID.flatMap(AVSpeechSynthesisVoice.init(identifier:))
    }

    /// What was last saved to My Sounds, so going back and forward without
    /// changes doesn't save a duplicate.
    var savedSignature: String?
    /// The My Sounds entry saved from these choices.
    var savedSoundID: UUID?
    /// When editing a renamed announcer ringtone: the name to save under
    /// (the spoken phrase stays the same).
    var titleOverride: String?

    /// The saved sound's name (and file name).
    var saveTitle: String { titleOverride ?? phrase }

    /// Identifies the current choices (phrase, voice, effect, tone).
    var signature: String {
        "\(source)|\(phrase)|\(voiceID ?? "")|\(recordingURL?.lastPathComponent ?? "")|\(trimStart)|\(trimEnd)|\(effect.rawValue)|\(includeTone)"
    }

    /// The recipe to store with the saved sound, so it can be edited later.
    /// Saves the kept part of a recording or import alongside it.
    func makeRecipe(library: SoundLibrary) -> SoundRecipe {
        var sourceFileName: String?
        if usesAudioFile, let url = recordingURL {
            sourceFileName = library.saveSource(from: url, start: trimStart, end: trimEnd)
        }
        let kind: SoundRecipe.Kind
        switch source {
        case .announcer: kind = .announcer
        case .recording: kind = .recording
        case .imported: kind = .imported
        }
        return SoundRecipe(kind: kind, phrase: phrase,
                           voiceID: source == .announcer ? voiceID : nil,
                           sourceFileName: sourceFileName,
                           effect: effect.rawValue, hasTone: includeTone)
    }

    /// A draft that reopens a saved sound in Style (its effect and tone can be
    /// changed; saving makes a new version).
    static func editing(_ sound: SavedSound) -> RingtoneDraft? {
        guard sound.isEditable, let recipe = sound.recipe else { return nil }
        let draft = RingtoneDraft()
        draft.effect = VoiceEffect(rawValue: recipe.effect) ?? .none
        draft.includeTone = recipe.hasTone
        switch recipe.kind {
        case .announcer:
            draft.source = .announcer
            draft.template = nil
            draft.customText = recipe.phrase
            draft.voiceID = recipe.voiceID
            if sound.title != recipe.phrase { draft.titleOverride = sound.title }
        case .recording, .imported:
            guard let url = sound.sourceURL else { return nil }
            draft.source = recipe.kind == .recording ? .recording : .imported
            draft.recordingURL = url
            let duration = RecordingLoader.duration(of: url)
            draft.recordingDuration = duration
            draft.trimStart = 0
            draft.trimEnd = duration
            draft.recordingTitle = sound.title
        }
        return draft
    }

    /// Clears the draft for the next ringtone, keeping the chosen voice.
    func resetForNextRingtone() {
        name = ""
        template = PhraseTemplate.all.first
        customText = ""
        effect = .none
        includeTone = true
        savedSignature = nil
        savedSoundID = nil
        titleOverride = nil
        source = .announcer
        recordingURL = nil
        recordingDuration = 0
        trimStart = 0
        trimEnd = 0
        recordingTitle = ""
    }
}
