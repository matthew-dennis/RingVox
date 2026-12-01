//
//  CoreTestView.swift
//  RingVox
//
//  DEBUG-only screen for proving the core idea on a real iPhone:
//  phrase → voice → effect → tone underneath → M4A → Share → Use as Ringtone.
//  Lists installed voices by quality so they can be compared by ear.

#if DEBUG
import SwiftUI
import AVFoundation

struct CoreTestView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var phrase = "Mom is calling"
    @State private var voices: [AVSpeechSynthesisVoice] = []
    @State private var voiceID = ""
    @State private var effect: VoiceEffect = .robot
    @State private var includeTone = true
    @State private var robot = RobotSettings.standard
    @State private var chipmunkSpeed = VoiceDSP.chipmunkSpeed

    @State private var result: RenderedRingtone?
    @State private var isRendering = false
    @State private var errorMessage: String?
    @State private var player: AVAudioPlayer?
    @State private var shareItem: ShareableURL?

    @State private var renderer = AnnouncerRenderer()

    private var selectedVoice: AVSpeechSynthesisVoice? {
        voices.first { $0.identifier == voiceID }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Phrase") {
                    TextField("Mom is calling", text: $phrase)
                }

                Section {
                    Picker("Voice", selection: $voiceID) {
                        ForEach(voices, id: \.identifier) { voice in
                            Text("\(voice.name) · \(AnnouncerRenderer.isNovelty(voice) ? "Novelty" : Self.qualityLabel(voice.quality)) · \(voice.language)")
                                .tag(voice.identifier)
                        }
                    }
                    .pickerStyle(.navigationLink)
                } header: {
                    Text("Voice")
                } footer: {
                    Text(voiceSummary)
                }

                Section("Style") {
                    Picker("Effect", selection: $effect) {
                        ForEach(VoiceEffect.allCases) { effect in
                            Text(effect.rawValue).tag(effect)
                        }
                    }
                    .pickerStyle(.segmented)
                    Toggle("Chime underneath", isOn: $includeTone)
                }

                if effect == .chipmunk {
                    Section {
                        tuningSlider("Speed", value: $chipmunkSpeed, range: 1.2...2.5, step: 0.05,
                                     label: String(format: "%.2f×", chipmunkSpeed))
                        Button("Reset to default") { chipmunkSpeed = VoiceDSP.chipmunkSpeed }
                    } header: {
                        Text("Chipmunk tuning")
                    } footer: {
                        Text("Higher is squeakier and faster. 1.5× ≈ 7 semitones up, 2× = one octave. Render after each change, then send me the number you like.")
                    }
                }

                if effect == .robot {
                    Section {
                        tuningSlider("Hum", value: $robot.carrier, range: 15...120, step: 1,
                                     label: "\(Int(robot.carrier)) Hz")
                        tuningSlider("Buzz", value: $robot.buzz, range: 0...1, step: 0.05,
                                     label: String(format: "%.2f", robot.buzz))
                        tuningSlider("Metal", value: Binding(
                                        get: { Double(robot.resonance) },
                                        set: { robot.resonance = Float($0) }),
                                     range: 0...0.85, step: 0.05,
                                     label: String(format: "%.2f", robot.resonance))
                        tuningSlider("Tinny", value: $robot.delayMs, range: 1...15, step: 0.5,
                                     label: String(format: "%.1f ms", robot.delayMs))
                        tuningSlider("Crunch", value: $robot.crunch, range: 0...1, step: 0.05,
                                     label: String(format: "%.2f", robot.crunch))
                        Button("Reset to default") { robot = .standard }
                    } header: {
                        Text("Robot tuning")
                    } footer: {
                        Text("Hum: lower is more classic sci-fi. Buzz: smooth to harsh. Metal: tube-like ring. Tinny: shorter is tinnier. Crunch: more digital. Render after each change, then send me the numbers you like.")
                    }
                }

                Section {
                    Button {
                        Task { await renderAndPlay() }
                    } label: {
                        if isRendering {
                            ProgressView()
                        } else {
                            Label("Render and play", systemImage: "waveform")
                        }
                    }
                    .disabled(isRendering || selectedVoice == nil)

                    if let result {
                        Button {
                            play(result.url)
                        } label: {
                            Label("Play again", systemImage: "play.fill")
                        }
                        Button {
                            shareItem = ShareableURL(url: result.url)
                        } label: {
                            Label("Set as ringtone", systemImage: "bell")
                        }
                    }
                } footer: {
                    if let result {
                        Text("\(result.url.lastPathComponent) · \(String(format: "%.1f", result.duration)) s · \(ByteCountFormatter.string(fromByteCount: result.fileSize, countStyle: .file)) · \(result.voiceName)\nIn the share sheet, tap Use as Ringtone.")
                    }
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Core test")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $shareItem) { item in
                ShareSheet(activityItems: [item.url])
            }
            .onAppear(perform: loadVoices)
        }
    }

    private var voiceSummary: String {
        let premium = voices.filter { $0.quality == .premium }.count
        let enhanced = voices.filter { $0.quality == .enhanced }.count
        let novelty = voices.filter { AnnouncerRenderer.isNovelty($0) }.count
        return "\(voices.count) English voices installed: \(premium) premium, \(enhanced) enhanced, \(novelty) novelty. More can be downloaded in Settings → Accessibility → Spoken Content → Voices."
    }

    private func loadVoices() {
        voices = AnnouncerRenderer.availableVoices()
        if voiceID.isEmpty, let best = voices.first {
            voiceID = best.identifier
        }
    }

    private func renderAndPlay() async {
        guard let voice = selectedVoice else { return }
        isRendering = true
        errorMessage = nil
        defer { isRendering = false }
        do {
            let rendered = try await renderer.render(text: phrase, voice: voice,
                                                     effect: effect, includeTone: includeTone,
                                                     robot: robot,
                                                     chipmunkSpeed: chipmunkSpeed)
            result = rendered
            play(rendered.url)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func play(_ url: URL) {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback)
            try AVAudioSession.sharedInstance().setActive(true)
            player = try AVAudioPlayer(contentsOf: url)
            player?.play()
        } catch {
            errorMessage = "Couldn't play the file: \(error.localizedDescription)"
        }
    }

    private func tuningSlider(_ title: String, value: Binding<Double>,
                              range: ClosedRange<Double>, step: Double, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(label)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Slider(value: value, in: range, step: step)
        }
    }

    private static func qualityLabel(_ quality: AVSpeechSynthesisVoiceQuality) -> String {
        switch quality {
        case .premium: return "Premium"
        case .enhanced: return "Enhanced"
        default: return "Default"
        }
    }
}

#Preview {
    CoreTestView()
}
#endif
