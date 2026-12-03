//
//  RecordView.swift
//  RingVox
//
//  Create with your own voice, step 1: record up to 30 seconds with the
//  microphone, then trim it.

import SwiftUI
import AVFoundation

struct RecordView: View {
    @Bindable var draft: RingtoneDraft
    let onMakeAnother: () -> Void

    @State private var recorder = VoiceRecorder()
    @State private var showTrim = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            Text(timeText)
                .font(.system(size: 56, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(recorder.isRecording ? Color.primary : Color.secondary)

            LevelMeter(level: recorder.level, isActive: recorder.isRecording)
                .frame(height: 48)
                .padding(.horizontal, 40)

            Button {
                Task { await toggleRecording() }
            } label: {
                ZStack {
                    Circle()
                        .strokeBorder(.tint, lineWidth: 4)
                        .frame(width: 84, height: 84)
                    if recorder.isRecording {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(.tint)
                            .frame(width: 32, height: 32)
                    } else {
                        Circle()
                            .fill(.tint)
                            .frame(width: 66, height: 66)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(recorder.isRecording ? "Stop recording" : "Start recording")

            Group {
                if recorder.permissionDenied {
                    VStack(spacing: 8) {
                        Text("RingVox needs the microphone to record your voice.")
                        Button("Open Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                openURL(url)
                            }
                        }
                    }
                } else if let error = recorder.errorText {
                    Text(error).foregroundStyle(.orange)
                } else {
                    Text(recorder.isRecording
                         ? "Tap to stop. Recording stops by itself at 30 seconds."
                         : "Tap to record. Say it however you like: a name, a joke, a song.")
                }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 32)

            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .navigationTitle("Record")
        .navigationDestination(isPresented: $showTrim) {
            TrimView(draft: draft, onMakeAnother: onMakeAnother)
        }
        .onDisappear { recorder.cancelIfRecording() }
    }

    private var timeText: String {
        let seconds = Int(recorder.elapsed)
        return String(format: "0:%02d", min(seconds, 30))
    }

    private func toggleRecording() async {
        if recorder.isRecording {
            recorder.stop()
        } else {
            await recorder.start { url, duration in
                draft.source = .recording
                draft.recordingURL = url
                draft.recordingDuration = duration
                draft.trimStart = 0
                draft.trimEnd = min(duration, VoiceRecorder.maxKeptLength)
                draft.savedSignature = nil
                showTrim = true
            }
        }
    }
}

/// A row of bars that rises and falls with the microphone level.
struct LevelMeter: View {
    let level: Float
    let isActive: Bool
    private let barCount = 24

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<barCount, id: \.self) { index in
                // Bars nearer the middle react more, for a lively shape
                let center = Float(barCount - 1) / 2
                let weight = 1 - abs(Float(index) - center) / (center + 1)
                let height = isActive ? max(0.08, level * (0.4 + 0.6 * weight)) : 0.08
                Capsule()
                    .fill(isActive ? AnyShapeStyle(.tint) : AnyShapeStyle(Color(.systemFill)))
                    .frame(maxHeight: .infinity)
                    .scaleEffect(x: 1, y: CGFloat(height), anchor: .center)
            }
        }
        .animation(.easeOut(duration: 0.08), value: level)
        .accessibilityHidden(true)
    }
}

/// Records the microphone to an M4A file, with a live level and elapsed time.
@Observable
final class VoiceRecorder {
    /// Recording stops by itself at this length.
    static let maxRecordingLength: Double = 30
    /// Longest part that can be kept (the ringtone also needs a short lead-in
    /// and must stay under 30 seconds).
    static let maxKeptLength: Double = 29

    private(set) var isRecording = false
    private(set) var elapsed: Double = 0
    /// Microphone level, 0…1.
    private(set) var level: Float = 0
    private(set) var permissionDenied = false
    private(set) var errorText: String?

    @ObservationIgnored private var recorder: AVAudioRecorder?
    @ObservationIgnored private var meterTask: Task<Void, Never>?
    @ObservationIgnored private var onFinish: ((URL, Double) -> Void)?

    func start(onFinish: @escaping (URL, Double) -> Void) async {
        errorText = nil
        guard await AVAudioApplication.requestRecordPermission() else {
            permissionDenied = true
            return
        }
        permissionDenied = false

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)

            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("recording-\(UUID().uuidString).m4a")
            let settings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: 44_100,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]
            let newRecorder = try AVAudioRecorder(url: url, settings: settings)
            newRecorder.isMeteringEnabled = true
            guard newRecorder.record(forDuration: Self.maxRecordingLength) else {
                errorText = "Couldn't start recording. Try again."
                return
            }
            recorder = newRecorder
            self.onFinish = onFinish
            elapsed = 0
            isRecording = true
            startMetering()
        } catch {
            errorText = "Couldn't start recording. Try again."
        }
    }

    func stop() {
        guard let recorder, isRecording else { return }
        let duration = recorder.currentTime
        recorder.stop()
        finish(url: recorder.url, duration: duration)
    }

    /// Leaving the screen mid-recording throws the recording away.
    func cancelIfRecording() {
        guard isRecording, let recorder else { return }
        recorder.stop()
        recorder.deleteRecording()
        reset()
    }

    private func startMetering() {
        meterTask?.cancel()
        meterTask = Task { [weak self] in
            while let self, self.isRecording, !Task.isCancelled {
                guard let recorder = self.recorder else { break }
                if recorder.isRecording {
                    recorder.updateMeters()
                    // averagePower is -160…0 dB; map roughly -50…0 dB to 0…1
                    let power = recorder.averagePower(forChannel: 0)
                    self.level = max(0, min(1, (power + 50) / 50))
                    self.elapsed = recorder.currentTime
                } else {
                    // Stopped by itself at the time limit
                    self.finish(url: recorder.url, duration: Self.maxRecordingLength)
                    break
                }
                try? await Task.sleep(for: .milliseconds(50))
            }
        }
    }

    private func finish(url: URL, duration: Double) {
        let callback = onFinish
        reset()
        // Use the file's real length when it can be read
        let measured = RecordingLoader.duration(of: url)
        callback?(url, measured > 0 ? measured : duration)
    }

    private func reset() {
        meterTask?.cancel()
        meterTask = nil
        recorder = nil
        onFinish = nil
        isRecording = false
        level = 0
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
    }
}
