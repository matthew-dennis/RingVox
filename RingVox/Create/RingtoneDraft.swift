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

    var name = ""
    /// The chosen template; nil means the user writes their own phrase.
    var template: PhraseTemplate? = PhraseTemplate.all.first
    var customText = ""
    var voiceID: String?
    var effect: VoiceEffect = .none
    var includeTone = true

    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var trimmedCustomText: String { customText.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// What the voice will say.
    var phrase: String {
        if let template { return template.phrase(for: trimmedName) }
        return trimmedCustomText
    }

    var voice: AVSpeechSynthesisVoice? {
        voiceID.flatMap(AVSpeechSynthesisVoice.init(identifier:))
    }

    /// What was last saved to My Sounds, so going back and forward without
    /// changes doesn't save a duplicate.
    var savedSignature: String?

    /// Identifies the current choices (phrase, voice, effect, tone).
    var signature: String {
        "\(phrase)|\(voiceID ?? "")|\(effect.rawValue)|\(includeTone)"
    }

    /// Clears the draft for the next ringtone, keeping the chosen voice.
    func resetForNextRingtone() {
        name = ""
        template = PhraseTemplate.all.first
        customText = ""
        effect = .none
        includeTone = true
        savedSignature = nil
    }
}
