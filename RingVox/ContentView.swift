//
//  ContentView.swift
//  RingVox
//
//  Created by Matthew Dennis on 12/26/25.
//
//  The app's root: three tabs (Create, Tones, My Sounds) with one banner ad below.

import SwiftUI

/// Root view: the tab bar plus a single shared banner ad.
struct ContentView: View {
    /// Available width for the banner ad, measured from the whole layout.
    @State private var bannerWidth: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            TabView {
                Tab("Create", systemImage: "waveform") {
                    CreateTab()
                }
                Tab("Tones", systemImage: "bell") {
                    TonesTab()
                }
                Tab("My Sounds", systemImage: "music.note.list") {
                    MySoundsTab()
                }
            }

            // One banner for the whole app, so only one ad loads at a time
            AdaptiveBanner(width: bannerWidth)
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { width in
            bannerWidth = width
        }
    }
}

// MARK: - Tabs (placeholders until each screen is built)

/// Create: where announcer ringtones are made (Write → Style → Set).
struct CreateTab: View {
    #if DEBUG
    @State private var showCoreTest = false
    #endif

    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label("Make a ringtone", systemImage: "waveform")
            } description: {
                Text("Type a name, pick a voice and an effect, and set it as your ringtone. This screen is coming next.")
            } actions: {
                #if DEBUG
                Button("Open core test") { showCoreTest = true }
                    .buttonStyle(.bordered)
                #endif
            }
            .navigationTitle("Create")
            .toolbar {
                #if DEBUG
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showCoreTest = true
                    } label: {
                        Image(systemName: "flask")
                    }
                    .accessibilityLabel("Core test")
                }
                #endif
                ToolbarItem(placement: .topBarTrailing) {
                    SettingsButton()
                }
            }
            #if DEBUG
            .sheet(isPresented: $showCoreTest) {
                CoreTestView()
            }
            #endif
        }
    }
}

/// Tones: the small library of ready-made tones.
struct TonesTab: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "Tones",
                systemImage: "bell",
                description: Text("Ready-made tones to use as ringtones, text tones and alarms, or under a voice.")
            )
            .navigationTitle("Tones")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    SettingsButton()
                }
            }
        }
    }
}

/// My Sounds: ringtones the user has made.
struct MySoundsTab: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "No sounds yet",
                systemImage: "music.note.list",
                description: Text("Ringtones you make will appear here.")
            )
            .navigationTitle("My Sounds")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    SettingsButton()
                }
            }
        }
    }
}

// MARK: - Shared pieces

/// Toolbar gear that opens Settings.
struct SettingsButton: View {
    @State private var showSettings = false

    var body: some View {
        Button {
            showSettings = true
        } label: {
            Image(systemName: "gearshape")
        }
        .accessibilityLabel("Settings")
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }
}

#Preview {
    ContentView()
}
