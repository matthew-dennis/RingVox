//
//  VoiceLibrary.swift
//  RingVox
//
//  Groups the installed English system voices for the voice picker and picks
//  a sensible default (best quality for the phone's own region).

import AVFoundation

nonisolated enum VoiceLibrary {
    struct Groups {
        /// Natural voices for the phone's own region (e.g. en-US), best quality first.
        var recommended: [AVSpeechSynthesisVoice]
        /// Natural voices with other English accents, grouped by accent.
        var otherEnglish: [AVSpeechSynthesisVoice]
        /// Apple's built-in novelty character voices (Zarvox, Whisper, Bells…).
        var fun: [AVSpeechSynthesisVoice]
    }

    static func groups(languageCode: String = preferredLanguageCode()) -> Groups {
        let english = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("en") }
        let natural = english.filter { !isNovelty($0) }
        let recommended = natural
            .filter { $0.language == languageCode }
            .sorted(by: qualityThenName)
        let otherEnglish = natural
            .filter { $0.language != languageCode }
            .sorted {
                $0.language != $1.language ? $0.language < $1.language : qualityThenName($0, $1)
            }
        let fun = english.filter(isNovelty).sorted { $0.name < $1.name }
        return Groups(recommended: recommended, otherEnglish: otherEnglish, fun: fun)
    }

    /// The voice a new ringtone starts with: the best natural voice for the
    /// phone's region, falling back to any English voice.
    static func defaultVoice() -> AVSpeechSynthesisVoice? {
        let groups = groups()
        return groups.recommended.first ?? groups.otherEnglish.first ?? groups.fun.first
    }

    /// The phone's speech language (e.g. "en-US"); US English if it isn't English.
    static func preferredLanguageCode() -> String {
        let code = AVSpeechSynthesisVoice.currentLanguageCode()
        return code.hasPrefix("en") ? code : "en-US"
    }

    static func isNovelty(_ voice: AVSpeechSynthesisVoice) -> Bool {
        voice.voiceTraits.contains(.isNoveltyVoice)
    }

    /// "Premium" or "Enhanced"; nil for the standard quality.
    static func qualityLabel(_ voice: AVSpeechSynthesisVoice) -> String? {
        switch voice.quality {
        case .premium: return "Premium"
        case .enhanced: return "Enhanced"
        default: return nil
        }
    }

    /// The accent in words, e.g. "English (United Kingdom)".
    static func accentName(_ voice: AVSpeechSynthesisVoice) -> String {
        Locale.current.localizedString(forIdentifier: voice.language) ?? voice.language
    }

    /// Best first: higher quality, then Apple's modern voices before the older
    /// robotic-sounding ones, then by name.
    private static func qualityThenName(_ a: AVSpeechSynthesisVoice, _ b: AVSpeechSynthesisVoice) -> Bool {
        if a.quality.rawValue != b.quality.rawValue { return a.quality.rawValue > b.quality.rawValue }
        if generation(a) != generation(b) { return generation(a) < generation(b) }
        return a.name < b.name
    }

    /// 0 = Apple's modern voices (e.g. Samantha, Ava), 1 = Eloquence voices
    /// (e.g. Eddy, Flo), 2 = classic Mac voices (e.g. Fred, Ralph, Kathy).
    private static func generation(_ voice: AVSpeechSynthesisVoice) -> Int {
        let id = voice.identifier
        if id.hasPrefix("com.apple.voice.") || id.hasPrefix("com.apple.ttsbundle.") { return 0 }
        if id.hasPrefix("com.apple.eloquence.") { return 1 }
        return 2
    }
}
