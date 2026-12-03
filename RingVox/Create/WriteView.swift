//
//  WriteView.swift
//  RingVox
//
//  Create, step 1 of 3: who's calling, what it says and which voice says it.
//  Defaults are preselected, so typing a name and tapping Preview works at once.

import SwiftUI
import AVFoundation
import UniformTypeIdentifiers

struct WriteView: View {
    @State private var draft = RingtoneDraft()
    @State private var renderer = AnnouncerRenderer()
    @State private var player = PreviewPlayer()
    @State private var isRendering = false
    @State private var hint: String?
    /// The next screen, if one is open. One destination for both, since
    /// SwiftUI honors only one `navigationDestination(isPresented:)` per view.
    @State private var route: Route?

    private enum Route: Hashable { case style, record, trim }

    @State private var showImporter = false
    @State private var importError: String?
    @FocusState private var focusedField: Field?

    private enum Field { case name, custom }

    var body: some View {
        Form {
            Section("Who's calling?") {
                TextField("Mom", text: $draft.name)
                    .font(.title3)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($focusedField, equals: .name)
            }

            Section("What should it say?") {
                ChipFlow(spacing: 8) {
                    ForEach(PhraseTemplate.all) { template in
                        Chip(title: template.phrase(for: chipName),
                             isSelected: draft.template == template) {
                            draft.template = template
                        }
                    }
                    Chip(title: "Write your own", systemImage: "pencil",
                         isSelected: draft.template == nil) {
                        draft.template = nil
                        focusedField = .custom
                    }
                }
                .padding(.vertical, 6)

                if draft.template == nil {
                    TextField("Pick up, it's your favorite person!", text: $draft.customText)
                        .submitLabel(.done)
                        .focused($focusedField, equals: .custom)
                }
            }

            Section("Voice") {
                NavigationLink {
                    VoicePickerView(selection: $draft.voiceID, samplePhrase: draft.phrase)
                } label: {
                    LabeledContent("Voice", value: voiceSummary)
                }
            }

            Section {
                Button {
                    player.stop()
                    focusedField = nil
                    route = .record
                } label: {
                    Label("Record your own voice", systemImage: "mic")
                }
                Button {
                    player.stop()
                    focusedField = nil
                    showImporter = true
                } label: {
                    Label("Import an audio file", systemImage: "square.and.arrow.down")
                }
            } header: {
                Text("Or use your own voice")
            } footer: {
                Text("Record yourself saying anything, or import a sound from Files. Trim it, then add an effect.")
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaBar(edge: .bottom) {
            bottomBar
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
            }
        }
        .navigationDestination(item: $route) { route in
            switch route {
            case .style: StyleView(draft: draft, onMakeAnother: makeAnother)
            case .record: RecordView(draft: draft, onMakeAnother: makeAnother)
            case .trim: TrimView(draft: draft, onMakeAnother: makeAnother)
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.audio]) { result in
            if case .success(let url) = result {
                importAudio(from: url)
            }
        }
        .alert("Couldn't open that file",
               isPresented: Binding(get: { importError != nil }, set: { if !$0 { importError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(importError ?? "")
        }
        .onAppear {
            if draft.voiceID == nil {
                draft.voiceID = VoiceLibrary.defaultVoice()?.identifier
            }
        }
        .onDisappear { player.stop() }
        .onChange(of: draft.name) { _, newValue in
            hint = nil
            if newValue.count > RingtoneDraft.maxNameLength {
                draft.name = String(newValue.prefix(RingtoneDraft.maxNameLength))
            }
        }
        .onChange(of: draft.customText) { hint = nil }
        .onChange(of: draft.template) { hint = nil }
    }

    /// Preview (secondary) and Next (the one primary action), always visible.
    private var bottomBar: some View {
        VStack(spacing: 8) {
            if let hint {
                Label(hint, systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(.orange)
            }
            HStack(spacing: 12) {
                Button {
                    Task { await togglePreview() }
                } label: {
                    HStack(spacing: 6) {
                        if isRendering {
                            ProgressView()
                        } else {
                            Image(systemName: player.isPlaying ? "stop.fill" : "play.fill")
                        }
                        Text(player.isPlaying ? "Stop" : "Preview")
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(isRendering)

                Button {
                    goToStyle()
                } label: {
                    Text("Next: style it")
                        .font(.headline)
                        .foregroundStyle(Color("AccentForeground"))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    /// The name shown inside the template chips.
    private var chipName: String {
        draft.trimmedName.isEmpty ? "Mom" : draft.trimmedName
    }

    private var voiceSummary: String {
        guard let voice = draft.voice else { return "Choose" }
        if let quality = VoiceLibrary.qualityLabel(voice) {
            return "\(voice.name) · \(quality)"
        }
        return voice.name
    }

    /// Checks the draft can be spoken; if not, explains why and focuses the field.
    private func validate() -> Bool {
        if draft.template != nil, draft.trimmedName.isEmpty {
            hint = "Type who's calling first."
            focusedField = .name
            return false
        }
        if draft.template == nil, draft.trimmedCustomText.isEmpty {
            hint = "Type what it should say first."
            focusedField = .custom
            return false
        }
        if draft.voice == nil {
            hint = "Choose a voice first."
            return false
        }
        hint = nil
        return true
    }

    private func togglePreview() async {
        if player.isPlaying {
            player.stop()
            return
        }
        guard validate(), let voice = draft.voice else { return }
        focusedField = nil
        isRendering = true
        defer { isRendering = false }
        do {
            let rendered = try await renderer.render(text: draft.phrase, voice: voice,
                                                     effect: .none, includeTone: false)
            try player.play(rendered.url)
        } catch {
            hint = error.localizedDescription
        }
    }

    private func goToStyle() {
        // Coming back from a recording, the typed phrase is used again
        draft.source = .announcer
        guard validate() else { return }
        player.stop()
        focusedField = nil
        route = .style
    }

    /// Copies the picked file into the app, checks it can be read (songs
    /// bought with copy protection can't), then opens Trim.
    private func importAudio(from url: URL) {
        let didAccess = url.startAccessingSecurityScopedResource()
        defer { if didAccess { url.stopAccessingSecurityScopedResource() } }

        let ext = url.pathExtension.isEmpty ? "m4a" : url.pathExtension
        let copy = FileManager.default.temporaryDirectory
            .appendingPathComponent("import-\(UUID().uuidString).\(ext)")
        do {
            try FileManager.default.copyItem(at: url, to: copy)
        } catch {
            importError = "RingVox couldn't copy that file. Try saving it to On My iPhone first."
            return
        }
        let duration = RecordingLoader.duration(of: copy)
        guard duration > 0.3 else {
            try? FileManager.default.removeItem(at: copy)
            importError = "RingVox can't read that file. Pick a DRM-free audio file, like an MP3, M4A or WAV."
            return
        }

        draft.source = .imported
        draft.recordingURL = copy
        draft.recordingDuration = duration
        draft.trimStart = 0
        draft.trimEnd = min(duration, VoiceRecorder.maxKeptLength)
        draft.recordingTitle = String(url.deletingPathExtension().lastPathComponent.prefix(40))
        draft.savedSignature = nil
        route = .trim
    }

    /// "Make another" on Set: back to Write with a fresh draft (voice kept).
    private func makeAnother() {
        route = nil
        draft.resetForNextRingtone()
    }
}

// MARK: - Voice picker

/// Installed voices, grouped. Tapping a voice selects it and plays the phrase
/// in that voice. Samples are rendered to a file first (like Preview), so no
/// voice cuts off the start of the phrase while it loads; each is remembered.
struct VoicePickerView: View {
    @Binding var selection: String?
    let samplePhrase: String

    @State private var groups = VoiceLibrary.groups()
    @State private var player = PreviewPlayer()
    /// Rendered samples by voice identifier.
    @State private var samples: [String: URL] = [:]
    /// The voice whose sample is being prepared.
    @State private var preparingID: String?

    var body: some View {
        List {
            voiceSection("Recommended", groups.recommended,
                         footer: "Sounds a bit robotic? More natural Enhanced and Premium voices are a free download in Settings → Accessibility → Spoken Content → Voices.")
            voiceSection("Fun voices", groups.fun, footer: nil)
            voiceSection("Other English accents", groups.otherEnglish, footer: nil)
        }
        .navigationTitle("Voice")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { player.stop() }
    }

    @ViewBuilder
    private func voiceSection(_ title: String, _ voices: [AVSpeechSynthesisVoice], footer: String?) -> some View {
        if !voices.isEmpty {
            Section {
                ForEach(voices, id: \.identifier) { voice in
                    row(for: voice)
                }
            } header: {
                Text(title)
            } footer: {
                if let footer { Text(footer) }
            }
        }
    }

    private func row(for voice: AVSpeechSynthesisVoice) -> some View {
        let isSelected = selection == voice.identifier
        return Button {
            selection = voice.identifier
            Task { await playSample(for: voice) }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(voice.name)
                        .foregroundStyle(.primary)
                    Text(detail(for: voice))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if preparingID == voice.identifier {
                    ProgressView()
                } else if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(.tint)
                        .fontWeight(.semibold)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func detail(for voice: AVSpeechSynthesisVoice) -> String {
        let accent = VoiceLibrary.accentName(voice)
        if let quality = VoiceLibrary.qualityLabel(voice) {
            return "\(accent) · \(quality)"
        }
        return accent
    }

    private func playSample(for voice: AVSpeechSynthesisVoice) async {
        player.stop()
        let id = voice.identifier
        if let url = samples[id] {
            try? player.play(url)
            return
        }
        preparingID = id
        defer { if preparingID == id { preparingID = nil } }
        let text = samplePhrase.isEmpty ? "Hi, I'm \(voice.name)." : samplePhrase
        // A file per voice, so quick taps on different voices don't collide
        let outputName = "sample-\(abs(id.hashValue))"
        guard let rendered = try? await AnnouncerRenderer().render(text: text, voice: voice,
                                                                   effect: .none, includeTone: false,
                                                                   outputName: outputName)
        else { return }
        samples[id] = rendered.url
        // Only play if this is still the voice the user tapped last
        if selection == id {
            try? player.play(rendered.url)
        }
    }
}

// MARK: - Chips

/// A selectable pill, filled with the accent color (or its own color, e.g. an
/// effect's) when selected.
struct Chip: View {
    let title: String
    var systemImage: String?
    /// Fill when selected and icon color otherwise; the accent color if nil.
    var color: Color?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .foregroundStyle(isSelected ? Color("AccentForeground") : (color ?? Color.primary))
                }
                Text(title)
                    .lineLimit(1)
            }
            .font(.subheadline)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .foregroundStyle(isSelected ? Color("AccentForeground") : Color.primary)
            .background {
                Capsule().fill(isSelected ? fill : AnyShapeStyle(Color(.tertiarySystemFill)))
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var fill: AnyShapeStyle {
        if let color { return AnyShapeStyle(color) }
        return AnyShapeStyle(.tint)
    }
}

/// Lays out children left to right, wrapping onto new lines as needed.
struct ChipFlow: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil))
            if x > 0, x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

#Preview {
    NavigationStack {
        WriteView()
            .navigationTitle("Create")
    }
    .tint(Color("AccentColor"))
}
