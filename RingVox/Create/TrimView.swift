//
//  TrimView.swift
//  RingVox
//
//  Create with your own voice, step 2: keep the best part of the recording
//  (under 30 seconds) and name it. Short fades are added automatically.

import SwiftUI

struct TrimView: View {
    @Bindable var draft: RingtoneDraft
    let onMakeAnother: () -> Void

    @State private var peaks: [Float] = []
    @State private var player = PreviewPlayer()
    @State private var showStyle = false
    @FocusState private var nameFocused: Bool

    /// Shortest part that can be kept.
    private static let minLength: Double = 0.5

    var body: some View {
        Form {
            Section("Name") {
                TextField("My recording", text: $draft.recordingTitle)
                    .submitLabel(.done)
                    .focused($nameFocused)
            }

            Section {
                VStack(spacing: 10) {
                    Group {
                        // The redraw timer runs only while playing (for the playhead)
                        if player.isPlaying {
                            TimelineView(.animation) { _ in
                                waveform(playhead: player.currentTime)
                            }
                        } else {
                            waveform(playhead: nil)
                        }
                    }
                    .frame(height: 72)

                    HStack {
                        Text(format(draft.trimStart))
                        Spacer()
                        Text("\(format(draft.trimEnd - draft.trimStart)) kept")
                            .fontWeight(.semibold)
                        Spacer()
                        Text(format(draft.trimEnd))
                    }
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            } header: {
                Text("Keep the best part")
            } footer: {
                Text("Drag the handles, or drag the highlighted part to move it. Ringtones must be under 30 seconds; a short fade is added at each end.")
            }
        }
        .navigationTitle("Trim")
        .scrollDismissesKeyboard(.interactively)
        .safeAreaBar(edge: .bottom) {
            HStack(spacing: 12) {
                Button {
                    togglePlayback()
                } label: {
                    Label(player.isPlaying ? "Stop" : "Play", systemImage: player.isPlaying ? "stop.fill" : "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Button {
                    player.stop()
                    nameFocused = false
                    showStyle = true
                } label: {
                    Text("Next: style it")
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
        .navigationDestination(isPresented: $showStyle) {
            StyleView(draft: draft, onMakeAnother: onMakeAnother)
        }
        .task {
            if let url = draft.recordingURL {
                peaks = WaveformSampler.peaks(of: url, count: 80)
            }
        }
        .onChange(of: draft.trimStart) { player.stop() }
        .onChange(of: draft.trimEnd) { player.stop() }
        .onDisappear { player.stop() }
    }

    private func waveform(playhead: Double?) -> some View {
        TrimWaveform(peaks: peaks,
                     duration: draft.recordingDuration,
                     start: $draft.trimStart,
                     end: $draft.trimEnd,
                     minLength: Self.minLength,
                     maxLength: VoiceRecorder.maxKeptLength,
                     playhead: playhead)
    }

    private func togglePlayback() {
        if player.isPlaying {
            player.stop()
        } else if let url = draft.recordingURL {
            try? player.play(url, from: draft.trimStart, to: draft.trimEnd)
        }
    }

    private func format(_ seconds: Double) -> String {
        String(format: "%.1f s", max(0, seconds))
    }
}

/// The recording's waveform with draggable start and end handles. The kept
/// part is drawn in the accent color; the rest is dimmed.
struct TrimWaveform: View {
    let peaks: [Float]
    let duration: Double
    @Binding var start: Double
    @Binding var end: Double
    let minLength: Double
    let maxLength: Double
    /// Current playback position in seconds, if playing.
    let playhead: Double?

    private let handleWidth: CGFloat = 14
    /// Where the selection started when a slide began (dragging the kept part).
    @State private var slideOrigin: (start: Double, end: Double)?

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width - handleWidth
            let startX = x(for: start, width: width)
            let endX = x(for: end, width: width)

            ZStack(alignment: .leading) {
                // Bars
                HStack(alignment: .center, spacing: 2) {
                    ForEach(peaks.indices, id: \.self) { index in
                        let time = duration * (Double(index) + 0.5) / Double(max(peaks.count, 1))
                        Capsule()
                            .fill(time >= start && time <= end ? AnyShapeStyle(.tint) : AnyShapeStyle(Color(.systemFill)))
                            .frame(height: max(4, CGFloat(peaks[index]) * geometry.size.height * 0.85))
                    }
                }
                .padding(.horizontal, handleWidth / 2)
                .frame(maxHeight: .infinity)

                // Selection outline; drag inside it to slide the kept part
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(.tint, lineWidth: 2)
                    .contentShape(Rectangle())
                    .frame(width: max(handleWidth, endX - startX + handleWidth))
                    .offset(x: startX)
                    .gesture(DragGesture(minimumDistance: 4, coordinateSpace: .named("trim"))
                        .onChanged { value in
                            let origin = slideOrigin ?? (start, end)
                            slideOrigin = origin
                            let shift = time(for: value.translation.width, width: width)
                            let length = origin.end - origin.start
                            let newStart = min(max(0, origin.start + shift), duration - length)
                            start = newStart
                            end = newStart + length
                        }
                        .onEnded { _ in slideOrigin = nil })

                // Playhead
                if let playhead {
                    Rectangle()
                        .fill(Color.primary)
                        .frame(width: 2)
                        .offset(x: x(for: playhead, width: width) + handleWidth / 2 - 1)
                        .allowsHitTesting(false)
                }

                handle
                    .offset(x: startX)
                    .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("trim")).onChanged { value in
                        let time = self.time(for: value.location.x - handleWidth / 2, width: width)
                        moveStart(to: time)
                    })
                    .accessibilityElement()
                    .accessibilityLabel("Start")
                    .accessibilityValue(String(format: "%.1f seconds", start))
                    .accessibilityAdjustableAction { direction in
                        moveStart(to: start + (direction == .increment ? 0.1 : -0.1))
                    }

                handle
                    .offset(x: endX)
                    .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("trim")).onChanged { value in
                        let time = self.time(for: value.location.x - handleWidth / 2, width: width)
                        moveEnd(to: time)
                    })
                    .accessibilityElement()
                    .accessibilityLabel("End")
                    .accessibilityValue(String(format: "%.1f seconds", end))
                    .accessibilityAdjustableAction { direction in
                        moveEnd(to: end + (direction == .increment ? 0.1 : -0.1))
                    }
            }
            .coordinateSpace(.named("trim"))
        }
    }

    /// Moves the start; if the kept part would get too long, the end follows.
    private func moveStart(to time: Double) {
        let newStart = min(max(0, time), end - minLength)
        start = newStart
        if end - newStart > maxLength { end = newStart + maxLength }
    }

    /// Moves the end; if the kept part would get too long, the start follows.
    private func moveEnd(to time: Double) {
        let newEnd = max(min(duration, time), start + minLength)
        end = newEnd
        if newEnd - start > maxLength { start = newEnd - maxLength }
    }

    private var handle: some View {
        RoundedRectangle(cornerRadius: 5)
            .fill(.tint)
            .frame(width: handleWidth)
            .overlay {
                Capsule()
                    .fill(Color("AccentForeground"))
                    .frame(width: 3, height: 18)
            }
            .contentShape(Rectangle().inset(by: -12))
    }

    private func x(for time: Double, width: CGFloat) -> CGFloat {
        guard duration > 0 else { return 0 }
        return CGFloat(time / duration) * width
    }

    private func time(for x: CGFloat, width: CGFloat) -> Double {
        guard width > 0 else { return 0 }
        return Double(max(0, min(width, x)) / width) * duration
    }
}
