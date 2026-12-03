//
//  AnnouncerRenderer.swift
//  RingVox
//
//  Renders a spoken announcer ringtone to an M4A file on device:
//  system voice (text-to-speech) → optional voice effect → optional tone underneath
//  (fixed mix, tone kept quiet under the voice) → AAC file under 30 seconds.

import AVFoundation

/// Voice effects offered on the Style screen.
enum VoiceEffect: String, CaseIterable, Identifiable {
    case none = "None"
    case robot = "Robot"
    case chipmunk = "Chipmunk"
    case deep = "Deep"
    case echo = "Echo"
    case reverse = "Reverse"

    var id: String { rawValue }

    /// SF Symbol shown on the effect's chip.
    var systemImage: String {
        switch self {
        case .none: return "waveform"
        case .robot: return "cpu"
        case .chipmunk: return "hare"
        case .deep: return "tortoise"
        case .echo: return "dot.radiowaves.right"
        case .reverse: return "backward"
        }
    }

    /// Asset-catalog color for the effect (light and dark shades; see TODO → Look).
    var colorName: String { "Effect\(rawValue)" }
}

/// A rendered ringtone file and facts about it.
struct RenderedRingtone {
    let url: URL
    let duration: Double
    let fileSize: Int64
    let voiceName: String
}

enum AnnouncerRenderError: LocalizedError {
    case emptyText
    case noSpeech
    case tooLong(Double)
    case renderFailed

    var errorDescription: String? {
        switch self {
        case .emptyText: return "Type something to say."
        case .noSpeech: return "The voice didn't produce any audio. Try another voice."
        case .tooLong(let seconds): return "That's \(Int(seconds.rounded())) seconds. Ringtones must be under 30 seconds."
        case .renderFailed: return "Couldn't create the ringtone file."
        }
    }
}

/// Renders announcer ringtones. Keep one instance alive while rendering
/// (the speech synthesizer must stay in memory until it finishes).
nonisolated final class AnnouncerRenderer: @unchecked Sendable {
    /// iOS rejects ringtones of 30 seconds or longer.
    static let maxDuration: Double = 29.5
    /// Silence before the voice starts, so the tone opens the ringtone.
    static let leadIn: Double = 0.4
    /// Time after the voice ends, so the ringtone doesn't cut off abruptly.
    static let tail: Double = 1.0
    /// Tone volume under the voice (fixed mix: the tone sits well below speech).
    static let toneVolume: Float = 0.22

    private static let outputSampleRate: Double = 44_100

    private var synthesizer: AVSpeechSynthesizer?

    /// English voices installed on this device: natural voices before novelty
    /// voices (Albert, Zarvox, Whisper…), then best quality first, then by name.
    static func availableVoices() -> [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("en") }
            .sorted {
                if isNovelty($0) != isNovelty($1) {
                    return !isNovelty($0)
                }
                if $0.quality.rawValue != $1.quality.rawValue {
                    return $0.quality.rawValue > $1.quality.rawValue
                }
                return $0.name < $1.name
            }
    }

    /// Apple's novelty voices (fun character voices like Zarvox or Whisper).
    static func isNovelty(_ voice: AVSpeechSynthesisVoice) -> Bool {
        voice.voiceTraits.contains(.isNoveltyVoice)
    }

    /// Renders the phrase to an M4A file in the temporary directory.
    func render(text: String,
                voice: AVSpeechSynthesisVoice,
                effect: VoiceEffect,
                includeTone: Bool,
                robot: RobotSettings = .standard,
                chipmunkSpeed: Double = VoiceDSP.chipmunkSpeed,
                outputName: String? = nil) async throws -> RenderedRingtone {
        let phrase = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !phrase.isEmpty else { throw AnnouncerRenderError.emptyText }

        let speech = try await synthesize(phrase, voice: voice)
        let url = Self.outputURL(for: outputName ?? phrase)
        let duration = try Self.mix(speech: speech, effect: effect, includeTone: includeTone,
                                    robot: robot, chipmunkSpeed: chipmunkSpeed, to: url)
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
        return RenderedRingtone(url: url, duration: duration, fileSize: size, voiceName: voice.name)
    }

    /// Renders a recording (already trimmed and faded, mono float) with an
    /// effect and optional tone to an M4A file named after `title`.
    func render(recording: AVAudioPCMBuffer,
                title: String,
                effect: VoiceEffect,
                includeTone: Bool,
                robot: RobotSettings = .standard,
                chipmunkSpeed: Double = VoiceDSP.chipmunkSpeed) throws -> RenderedRingtone {
        let url = Self.outputURL(for: title)
        let duration = try Self.mix(speech: recording, effect: effect, includeTone: includeTone,
                                    robot: robot, chipmunkSpeed: chipmunkSpeed, to: url)
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
        return RenderedRingtone(url: url, duration: duration, fileSize: size, voiceName: "Your voice")
    }

    // MARK: - Speech

    /// Collects the synthesizer's audio into one float buffer.
    private func synthesize(_ text: String, voice: AVSpeechSynthesisVoice) async throws -> AVAudioPCMBuffer {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice

        let synth = AVSpeechSynthesizer()
        synthesizer = synth
        defer { synthesizer = nil }

        let collector = SpeechCollector()
        return try await withCheckedThrowingContinuation { continuation in
            synth.write(utterance) { @Sendable buffer in
                collector.receive(buffer, continuation: continuation)
            }
        }
    }

    // MARK: - Mixing

    /// Mixes voice (with effect) and tone offline and writes an AAC file.
    /// Returns the duration in seconds.
    private static func mix(speech: AVAudioPCMBuffer,
                            effect: VoiceEffect,
                            includeTone: Bool,
                            robot: RobotSettings,
                            chipmunkSpeed: Double,
                            to url: URL) throws -> Double {
        let speechFormat = speech.format

        // Robot, Chipmunk, Echo and Reverse are processed directly on the
        // samples; Deep runs as a pitch-shift audio unit in the engine below.
        var voice: AVAudioPCMBuffer
        switch effect {
        case .robot: voice = VoiceDSP.robot(speech, settings: robot) ?? speech
        case .chipmunk: voice = VoiceDSP.speedUp(speech, by: chipmunkSpeed) ?? speech
        case .echo: voice = VoiceDSP.echo(speech) ?? speech
        case .reverse: voice = VoiceDSP.reverse(speech) ?? speech
        case .none, .deep: voice = speech
        }

        // Echo adds a tail; if that alone pushes a long clip over the limit,
        // fade the tail out early instead of failing
        let speechDuration = Double(speech.frameLength) / speechFormat.sampleRate
        let allowed = maxDuration - leadIn - 0.05
        if Double(voice.frameLength) / speechFormat.sampleRate > allowed, speechDuration <= allowed {
            voice = VoiceDSP.fitted(voice, maxSeconds: allowed) ?? voice
        }

        let voiceDuration = Double(voice.frameLength) / speechFormat.sampleRate
        guard leadIn + voiceDuration < maxDuration else {
            throw AnnouncerRenderError.tooLong(leadIn + voiceDuration)
        }
        let totalDuration = min(leadIn + voiceDuration + tail, maxDuration)

        let engine = AVAudioEngine()

        // Voice chain: player → effect → main mixer
        let voicePlayer = AVAudioPlayerNode()
        engine.attach(voicePlayer)
        var lastNode: AVAudioNode = voicePlayer
        switch effect {
        case .none, .robot, .chipmunk, .echo, .reverse:
            break
        case .deep:
            let timePitch = AVAudioUnitTimePitch()
            timePitch.pitch = -550
            engine.attach(timePitch)
            engine.connect(lastNode, to: timePitch, format: speechFormat)
            lastNode = timePitch
        }
        engine.connect(lastNode, to: engine.mainMixerNode, format: speechFormat)

        // Tone underneath (self-generated chime)
        var tonePlayer: AVAudioPlayerNode?
        var toneBuffer: AVAudioPCMBuffer?
        if includeTone, let chime = ToneGenerator.chime(duration: totalDuration, sampleRate: outputSampleRate) {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: chime.format)
            player.volume = toneVolume
            tonePlayer = player
            toneBuffer = chime
        }

        guard let outputFormat = AVAudioFormat(standardFormatWithSampleRate: outputSampleRate, channels: 2) else {
            throw AnnouncerRenderError.renderFailed
        }
        try engine.enableManualRenderingMode(.offline, format: outputFormat, maximumFrameCount: 4096)
        try engine.start()

        voicePlayer.scheduleBuffer(
            voice,
            at: AVAudioTime(sampleTime: AVAudioFramePosition(leadIn * speechFormat.sampleRate),
                            atRate: speechFormat.sampleRate)
        )
        voicePlayer.play()
        if let tonePlayer, let toneBuffer {
            tonePlayer.scheduleBuffer(toneBuffer, at: nil)
            tonePlayer.play()
        }

        try? FileManager.default.removeItem(at: url)
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: outputSampleRate,
            AVNumberOfChannelsKey: 2,
            AVEncoderBitRateKey: 128_000
        ]
        let file = try AVAudioFile(forWriting: url, settings: settings,
                                   commonFormat: .pcmFormatFloat32, interleaved: false)
        guard let renderBuffer = AVAudioPCMBuffer(pcmFormat: engine.manualRenderingFormat,
                                                  frameCapacity: engine.manualRenderingMaximumFrameCount) else {
            throw AnnouncerRenderError.renderFailed
        }

        let totalFrames = AVAudioFramePosition(totalDuration * outputSampleRate)
        while engine.manualRenderingSampleTime < totalFrames {
            let remaining = totalFrames - engine.manualRenderingSampleTime
            let frames = AVAudioFrameCount(min(Int64(renderBuffer.frameCapacity), remaining))
            switch try engine.renderOffline(frames, to: renderBuffer) {
            case .success:
                try file.write(from: renderBuffer)
            case .insufficientDataFromInputNode, .cannotDoInCurrentContext:
                continue
            case .error:
                throw AnnouncerRenderError.renderFailed
            @unknown default:
                throw AnnouncerRenderError.renderFailed
            }
        }

        voicePlayer.stop()
        tonePlayer?.stop()
        engine.stop()
        file.close()
        return totalDuration
    }

    /// A readable, unique-enough file name, e.g. "Mom is calling.m4a".
    private static func outputURL(for phrase: String) -> URL {
        let cleaned = phrase
            .components(separatedBy: CharacterSet(charactersIn: "/\\:?%*|\"<>"))
            .joined()
            .prefix(40)
        let name = cleaned.isEmpty ? "RingVox" : String(cleaned)
        return FileManager.default.temporaryDirectory.appendingPathComponent("\(name).m4a")
    }
}

// MARK: - Recordings

nonisolated enum RecordingLoader {
    /// Short fade at each end of a trimmed recording so it doesn't click.
    static let fade: Double = 0.03

    /// Loads `start…end` seconds of a recording as one mono float buffer,
    /// with short fades in and out.
    static func load(_ url: URL, start: Double, end: Double) -> AVAudioPCMBuffer? {
        guard let file = try? AVAudioFile(forReading: url) else { return nil }
        let format = file.processingFormat
        let sampleRate = format.sampleRate
        let totalFrames = AVAudioFramePosition(file.length)
        let startFrame = max(0, min(totalFrames, AVAudioFramePosition(start * sampleRate)))
        let endFrame = max(startFrame, min(totalFrames, AVAudioFramePosition(end * sampleRate)))
        let count = AVAudioFrameCount(endFrame - startFrame)
        guard count > 0,
              let source = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count) else { return nil }
        file.framePosition = startFrame
        guard (try? file.read(into: source, frameCount: count)) != nil,
              let channels = source.floatChannelData,
              let monoFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let mono = AVAudioPCMBuffer(pcmFormat: monoFormat, frameCapacity: source.frameLength),
              let destination = mono.floatChannelData?[0] else { return nil }

        let frames = Int(source.frameLength)
        let channelCount = Int(format.channelCount)
        mono.frameLength = source.frameLength
        let fadeFrames = max(1, min(frames / 2, Int(fade * sampleRate)))
        for i in 0..<frames {
            var sum: Float = 0
            for channel in 0..<channelCount { sum += channels[channel][i] }
            var sample = sum / Float(channelCount)
            if i < fadeFrames { sample *= Float(i) / Float(fadeFrames) }
            if i >= frames - fadeFrames { sample *= Float(frames - 1 - i) / Float(fadeFrames) }
            destination[i] = sample
        }
        return mono
    }

    /// Length of a recording in seconds.
    static func duration(of url: URL) -> Double {
        guard let file = try? AVAudioFile(forReading: url) else { return 0 }
        return Double(file.length) / file.processingFormat.sampleRate
    }
}

// MARK: - Speech collection

/// Gathers the synthesizer's buffers (called on a background queue) and
/// resumes once the end-of-speech marker (an empty buffer) arrives.
nonisolated private final class SpeechCollector: @unchecked Sendable {
    private let lock = NSLock()
    private var chunks: [AVAudioPCMBuffer] = []
    private var finished = false

    func receive(_ buffer: AVAudioBuffer,
                 continuation: CheckedContinuation<AVAudioPCMBuffer, Error>) {
        lock.lock()
        defer { lock.unlock() }
        guard !finished, let pcm = buffer as? AVAudioPCMBuffer else { return }

        if pcm.frameLength == 0 {
            finished = true
            if let joined = Self.join(chunks) {
                continuation.resume(returning: joined)
            } else {
                continuation.resume(throwing: AnnouncerRenderError.noSpeech)
            }
            return
        }
        if let floatCopy = Self.toFloat(pcm) {
            chunks.append(floatCopy)
        }
    }

    /// Converts a speech buffer (often 16-bit) to standard mono float format.
    private static func toFloat(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: buffer.format.sampleRate, channels: 1),
              let output = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: buffer.frameLength),
              let converter = AVAudioConverter(from: buffer.format, to: format) else { return nil }
        do {
            try converter.convert(to: output, from: buffer)
            return output
        } catch {
            return nil
        }
    }

    /// Joins the chunks into one continuous buffer.
    private static func join(_ chunks: [AVAudioPCMBuffer]) -> AVAudioPCMBuffer? {
        guard let first = chunks.first else { return nil }
        let total = chunks.reduce(0) { $0 + $1.frameLength }
        guard total > 0,
              let joined = AVAudioPCMBuffer(pcmFormat: first.format, frameCapacity: total),
              let destination = joined.floatChannelData?[0] else { return nil }
        var offset = 0
        for chunk in chunks {
            guard let source = chunk.floatChannelData?[0] else { continue }
            let count = Int(chunk.frameLength)
            destination.advanced(by: offset).update(from: source, count: count)
            offset += count
        }
        joined.frameLength = total
        return joined
    }
}

// MARK: - Voice effects on samples

/// Settings for the Robot effect (tunable from the debug core test).
/// Defaults were tuned by ear on an iPhone (2026-12-01).
nonisolated struct RobotSettings: Equatable, Sendable {
    /// Ring-modulation "hum" frequency in Hz (lower = more classic sci-fi robot).
    var carrier: Double = 60
    /// How square (buzzy) the hum is: 0 = smooth sine, 1 = harsh square.
    var buzz: Double = 0
    /// Metallic resonance strength, 0…0.85.
    var resonance: Float = 0.7
    /// Resonance delay in milliseconds (shorter = tinnier).
    var delayMs: Double = 10
    /// Digital crunch, 0…1 (fewer bits and a lower sample rate).
    var crunch: Double = 0.4

    static let standard = RobotSettings()
}

/// Effects applied directly to the mono float speech buffer.
nonisolated enum VoiceDSP {
    /// Classic sci-fi robot: ring modulation (the voice multiplied by a low
    /// "hum") gives the buzzy, metallic tone; a short feedback delay adds a
    /// tinny resonance, as if speaking through a metal tube; optional digital
    /// crunch makes it sound more electronic.
    static func robot(_ input: AVAudioPCMBuffer,
                      settings: RobotSettings = .standard) -> AVAudioPCMBuffer? {
        let frames = Int(input.frameLength)
        let sampleRate = input.format.sampleRate
        guard frames > 0,
              let source = input.floatChannelData?[0],
              let output = AVAudioPCMBuffer(pcmFormat: input.format, frameCapacity: input.frameLength),
              let destination = output.floatChannelData?[0] else { return nil }
        output.frameLength = input.frameLength

        let delayFrames = max(1, Int(settings.delayMs / 1000 * sampleRate))
        let phaseStep = 2 * Double.pi * settings.carrier / sampleRate
        let buzz = min(max(settings.buzz, 0), 1)
        let feedback = min(max(settings.resonance, 0), 0.85)
        let crunch = min(max(settings.crunch, 0), 1)
        // Crunch: quantize to fewer levels and hold each sample for a few frames
        let levels = Float(pow(2.0, 16.0 - crunch * 11.0))
        let holdFrames = 1 + Int(crunch * 5)
        var held: Float = 0
        var inputPeak: Float = 0
        var outputPeak: Float = 0

        for i in 0..<frames {
            var x = source[i]
            inputPeak = max(inputPeak, abs(x))
            if crunch > 0 {
                if i % holdFrames == 0 { held = (x * levels).rounded() / levels }
                x = held
            }
            let sine = sin(phaseStep * Double(i))
            let carrier = Float((1 - buzz) * sine + buzz * (sine >= 0 ? 1 : -1))
            let modulated = x * carrier
            let echo = i >= delayFrames ? destination[i - delayFrames] * feedback : 0
            let y = modulated + echo
            destination[i] = y
            outputPeak = max(outputPeak, abs(y))
        }

        // Match the original loudness so Robot isn't quieter or clipping
        if outputPeak > 0, inputPeak > 0 {
            let gain = inputPeak / outputPeak
            for i in 0..<frames { destination[i] *= gain }
        }
        return output
    }
}

extension VoiceDSP {
    /// Chipmunk playback speed (1.8 ≈ 10 semitones higher, 45% shorter).
    static let chipmunkSpeed: Double = 1.8

    /// Plays the voice faster, which raises pitch and speed together like a
    /// sped-up tape: the classic cartoon chipmunk. Sounds more natural than a
    /// pitch shift, which smears the voice.
    static func speedUp(_ input: AVAudioPCMBuffer, by speed: Double) -> AVAudioPCMBuffer? {
        let inputFrames = Int(input.frameLength)
        let rate = max(speed, 1.0)
        let outputFrames = Int(Double(inputFrames) / rate)
        guard inputFrames > 1, outputFrames > 0,
              let source = input.floatChannelData?[0],
              let output = AVAudioPCMBuffer(pcmFormat: input.format, frameCapacity: AVAudioFrameCount(outputFrames)),
              let destination = output.floatChannelData?[0] else { return nil }
        output.frameLength = AVAudioFrameCount(outputFrames)
        for j in 0..<outputFrames {
            // Linear interpolation between neighbouring input samples
            let position = Double(j) * rate
            let index = min(Int(position), inputFrames - 2)
            let fraction = Float(position - Double(index))
            destination[j] = source[index] * (1 - fraction) + source[index + 1] * fraction
        }
        return output
    }

    /// Repeating echo, as if calling across a canyon. The buffer grows by
    /// `tail` seconds so the echoes can ring out.
    static func echo(_ input: AVAudioPCMBuffer,
                     delay: Double = 0.28,
                     feedback: Float = 0.42,
                     tail: Double = 1.2) -> AVAudioPCMBuffer? {
        let inputFrames = Int(input.frameLength)
        let sampleRate = input.format.sampleRate
        let totalFrames = inputFrames + Int(tail * sampleRate)
        guard inputFrames > 0,
              let source = input.floatChannelData?[0],
              let output = AVAudioPCMBuffer(pcmFormat: input.format, frameCapacity: AVAudioFrameCount(totalFrames)),
              let destination = output.floatChannelData?[0] else { return nil }
        output.frameLength = AVAudioFrameCount(totalFrames)

        let delayFrames = max(1, Int(delay * sampleRate))
        var inputPeak: Float = 0
        var outputPeak: Float = 0
        for i in 0..<totalFrames {
            let x = i < inputFrames ? source[i] : 0
            inputPeak = max(inputPeak, abs(x))
            let repeatEcho = i >= delayFrames ? destination[i - delayFrames] * feedback : 0
            let y = x + repeatEcho
            destination[i] = y
            outputPeak = max(outputPeak, abs(y))
        }
        if outputPeak > inputPeak, outputPeak > 0 {
            let gain = inputPeak / outputPeak
            for i in 0..<totalFrames { destination[i] *= gain }
        }
        return output
    }

    /// Cuts a buffer to at most `maxSeconds`, fading out the last part.
    static func fitted(_ input: AVAudioPCMBuffer, maxSeconds: Double, fade: Double = 0.3) -> AVAudioPCMBuffer? {
        let sampleRate = input.format.sampleRate
        let frames = min(Int(input.frameLength), Int(maxSeconds * sampleRate))
        guard frames > 0,
              let source = input.floatChannelData?[0],
              let output = AVAudioPCMBuffer(pcmFormat: input.format, frameCapacity: AVAudioFrameCount(frames)),
              let destination = output.floatChannelData?[0] else { return nil }
        output.frameLength = AVAudioFrameCount(frames)
        let fadeFrames = max(1, min(frames, Int(fade * sampleRate)))
        for i in 0..<frames {
            let remaining = frames - i
            let gain: Float = remaining < fadeFrames ? Float(remaining) / Float(fadeFrames) : 1
            destination[i] = source[i] * gain
        }
        return output
    }

    /// The speech played backwards.
    static func reverse(_ input: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
        let frames = Int(input.frameLength)
        guard frames > 0,
              let source = input.floatChannelData?[0],
              let output = AVAudioPCMBuffer(pcmFormat: input.format, frameCapacity: input.frameLength),
              let destination = output.floatChannelData?[0] else { return nil }
        output.frameLength = input.frameLength
        for i in 0..<frames {
            destination[i] = source[frames - 1 - i]
        }
        return output
    }
}

// MARK: - Tone

/// Generates simple self-made tones (no licensing needed).
nonisolated enum ToneGenerator {
    /// A soft two-note chime (E6 then C6) repeating every 1.6 seconds.
    static func chime(duration: Double, sampleRate: Double) -> AVAudioPCMBuffer? {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return nil }
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let samples = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount
        samples.update(repeating: 0, count: Int(frameCount))

        let notes: [(offset: Double, frequency: Double)] = [(0.0, 1318.51), (0.3, 1046.50)]
        let period = 1.6
        let noteLength = 1.2
        var start = 0.0
        while start < duration {
            for note in notes {
                let noteStart = Int((start + note.offset) * sampleRate)
                let noteFrames = Int(noteLength * sampleRate)
                for i in 0..<noteFrames {
                    let index = noteStart + i
                    guard index < Int(frameCount) else { break }
                    let t = Double(i) / sampleRate
                    let envelope = exp(-t * 4.0) * min(1.0, t * 200.0) // fast attack, bell-like decay
                    let fundamental = sin(2 * .pi * note.frequency * t)
                    let overtone = 0.3 * sin(2 * .pi * note.frequency * 2.0 * t)
                    samples[index] += Float(0.35 * envelope * (fundamental + overtone))
                }
            }
            start += period
        }
        return buffer
    }
}
