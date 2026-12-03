//
//  StyleView.swift
//  RingVox
//
//  Create, step 2 of 3: pick an effect and a tone underneath. Every change
//  re-renders the ringtone and plays it, so you always hear what you'll get.

import SwiftUI
import AVFoundation

struct StyleView: View {
    @Bindable var draft: RingtoneDraft
    /// Passed on to Set: returns to Write with a fresh draft.
    var onMakeAnother: () -> Void = {}
    var finishTitle = "Make another"
    var finishIcon = "plus.circle"

    @State private var player = PreviewPlayer()
    @State private var rendered: RenderedRingtone?
    @State private var peaks: [Float] = []
    @State private var isRendering = false
    @State private var needsRerender = false
    @State private var errorText: String?
    @State private var showSet = false

    var body: some View {
        Form {
            Section {
                previewCard
            }

            Section("Effect") {
                ChipFlow(spacing: 8) {
                    ForEach(VoiceEffect.allCases) { effect in
                        Chip(title: effect.rawValue,
                             systemImage: effect.systemImage,
                             color: Color(effect.colorName),
                             isSelected: draft.effect == effect) {
                            draft.effect = effect
                        }
                    }
                }
                .padding(.vertical, 6)
            }

            Section("Tone underneath") {
                ChipFlow(spacing: 8) {
                    Chip(title: "No tone", systemImage: "speaker.slash",
                         isSelected: !draft.includeTone) {
                        draft.includeTone = false
                    }
                    Chip(title: "Chime", systemImage: "bell",
                         isSelected: draft.includeTone) {
                        draft.includeTone = true
                    }
                }
                .padding(.vertical, 6)
            }
        }
        .navigationTitle("Style")
        .safeAreaBar(edge: .bottom) {
            bottomBar
        }
        .navigationDestination(isPresented: $showSet) {
            if let rendered {
                SetView(draft: draft, rendered: rendered, onMakeAnother: onMakeAnother,
                        finishTitle: finishTitle, finishIcon: finishIcon)
            }
        }
        .task { requestRender() }
        .onChange(of: draft.effect) { requestRender() }
        .onChange(of: draft.includeTone) { requestRender() }
        .onDisappear { player.stop() }
    }

    // MARK: - Preview card

    private var effectColor: Color { Color(draft.effect.colorName) }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("“\(draft.phrase)”")
                    .font(.title3.weight(.semibold))
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                Button {
                    togglePlayback()
                } label: {
                    ZStack {
                        Circle().fill(effectColor)
                        if isRendering {
                            ProgressView()
                                .tint(Color("AccentForeground"))
                        } else {
                            Image(systemName: player.isPlaying ? "stop.fill" : "play.fill")
                                .foregroundStyle(Color("AccentForeground"))
                        }
                    }
                    .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(player.isPlaying ? "Stop" : "Play")

                PlaybackWaveform(peaks: peaks, player: player, color: effectColor)
                    .frame(height: 44)
                .opacity(isRendering ? 0.4 : 1)
                .accessibilityHidden(true)
            }

            if let errorText {
                Label(errorText, systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(.orange)
            }
        }
        .padding(.vertical, 4)
    }

    private var subtitle: String {
        var parts: [String] = []
        parts.append(draft.voiceLabel)
        parts.append(draft.effect.rawValue)
        parts.append(draft.includeTone ? "Chime" : "No tone")
        if let rendered { parts.append(String(format: "%.1f s", rendered.duration)) }
        return parts.joined(separator: " · ")
    }

    // MARK: - Bottom bar

    private var bottomBar: some View {
        Button {
            player.stop()
            showSet = true
        } label: {
            Text("Next: save it")
                .font(.headline)
                .foregroundStyle(Color("AccentForeground"))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(rendered == nil)
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    // MARK: - Rendering

    /// Re-renders after a change. Changes made while a render is running are
    /// picked up by one more render when it finishes (renders never overlap,
    /// since they write the same file).
    private func requestRender() {
        if isRendering {
            needsRerender = true
            return
        }
        Task { await renderLoop() }
    }

    private func renderLoop() async {
        isRendering = true
        player.stop()
        repeat {
            needsRerender = false
            let renderer = AnnouncerRenderer()
            do {
                let result = try await render(with: renderer)
                rendered = result
                peaks = WaveformSampler.peaks(of: result.url, count: 48)
                errorText = nil
            } catch {
                rendered = nil
                errorText = error.localizedDescription
            }
        } while needsRerender
        isRendering = false
        if let rendered {
            try? player.play(rendered.url)
        }
    }

    /// Renders the announcer phrase, or the trimmed recording.
    private func render(with renderer: AnnouncerRenderer) async throws -> RenderedRingtone {
        switch draft.source {
        case .announcer:
            guard let voice = draft.voice else { throw AnnouncerRenderError.renderFailed }
            return try await renderer.render(text: draft.phrase, voice: voice,
                                             effect: draft.effect, includeTone: draft.includeTone)
        case .recording, .imported:
            guard let url = draft.recordingURL,
                  let recording = RecordingLoader.load(url, start: draft.trimStart, end: draft.trimEnd)
            else { throw AnnouncerRenderError.noSpeech }
            return try renderer.render(recording: recording, title: draft.phrase,
                                       effect: draft.effect, includeTone: draft.includeTone)
        }
    }

    private func togglePlayback() {
        if player.isPlaying {
            player.stop()
        } else if let rendered {
            try? player.play(rendered.url)
        } else {
            requestRender()
        }
    }
}

// MARK: - Waveform

/// A row of bars showing the sound's loudness over time. Bars before
/// `progress` are drawn in `color`; the rest are gray.
struct WaveformView: View {
    let peaks: [Float]
    let progress: Double
    let color: Color

    var body: some View {
        GeometryReader { geometry in
            HStack(alignment: .center, spacing: 2) {
                ForEach(peaks.indices, id: \.self) { index in
                    Capsule()
                        .fill(Double(index) / Double(max(peaks.count, 1)) < progress ? color : Color(.systemFill))
                        .frame(height: max(4, CGFloat(peaks[index]) * geometry.size.height))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// A waveform that fills in with `color` while `player` plays. The animation
/// timer runs only during playback; a paused timer wouldn't redraw when new
/// peaks arrive.
struct PlaybackWaveform: View {
    let peaks: [Float]
    let player: PreviewPlayer
    let color: Color

    var body: some View {
        if player.isPlaying {
            TimelineView(.animation) { _ in
                WaveformView(peaks: peaks, progress: player.progress, color: color)
            }
        } else {
            WaveformView(peaks: peaks, progress: 1, color: color)
        }
    }
}

/// Reads an audio file and reduces it to a few loudness peaks for drawing.
/// Reads in chunks, so long imported songs don't have to fit in memory.
nonisolated enum WaveformSampler {
    static func peaks(of url: URL, count: Int) -> [Float] {
        guard count > 0,
              let file = try? AVAudioFile(forReading: url),
              file.length > 0 else { return [] }

        let totalFrames = file.length
        let framesPerBar = max(1, totalFrames / AVAudioFramePosition(count))
        let chunkSize: AVAudioFrameCount = 32_768
        guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat,
                                            frameCapacity: chunkSize) else { return [] }

        var peaks = [Float](repeating: 0, count: count)
        var position: AVAudioFramePosition = 0
        while position < totalFrames {
            buffer.frameLength = 0
            guard (try? file.read(into: buffer, frameCount: chunkSize)) != nil,
                  buffer.frameLength > 0,
                  let channels = buffer.floatChannelData else { break }
            let channelCount = Int(file.processingFormat.channelCount)
            for i in 0..<Int(buffer.frameLength) {
                let bar = min(count - 1, Int((position + AVAudioFramePosition(i)) / framesPerBar))
                var sample: Float = 0
                for channel in 0..<channelCount { sample = max(sample, abs(channels[channel][i])) }
                if sample > peaks[bar] { peaks[bar] = sample }
            }
            position += AVAudioFramePosition(buffer.frameLength)
        }
        let loudest = peaks.max() ?? 0
        return loudest > 0 ? peaks.map { $0 / loudest } : peaks
    }
}

#Preview {
    let draft = RingtoneDraft()
    draft.name = "Grandma"
    draft.voiceID = VoiceLibrary.defaultVoice()?.identifier
    return NavigationStack {
        StyleView(draft: draft)
    }
    .tint(Color("AccentColor"))
}
