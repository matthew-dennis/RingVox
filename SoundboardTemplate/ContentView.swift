//
//  ContentView.swift
//  SoundboardTemplate
//
//  Created by Matthew Dennis on 12/26/25.
//
//  This is the main content view of the app, containing the header, soundboard grid, and banner ad.

import SwiftUI
import GoogleMobileAds

/// The main content view that serves as the root of the app's user interface.
/// It arranges the header, soundboard grid, and banner ad in a vertical stack.
struct ContentView: View {
    /// Reference to AdManager to get the ad unit ID
    @ObservedObject private var adManager = AdManager.shared

    /// Available width for the banner ad, measured from the layout.
    @State private var adWidth: CGFloat = 0

    var body: some View {
        // Vertical stack with no spacing between elements
        VStack(spacing: 0) {
            // Header area with app title and settings button
            HeaderView()
            
            // Scrollable grid of sound buttons
            SoundboardGridView()

            // Banner ad sits in the layout between the grid and the controls,
            // so it never covers grid content or the control bar.
            // Anchored adaptive size: full screen width, with the height Google picks
            // for that width, so the ad fills the row edge to edge.
            if adWidth > 0 {
                let adSize = currentOrientationAnchoredAdaptiveBanner(width: adWidth)
                // Explicit width: the banner's own intrinsic size can be wider than the
                // screen (e.g. a 728pt creative), which would otherwise stretch the layout
                BannerAdView(adUnitID: adManager.adUnitID, adSize: adSize)
                    .frame(width: adWidth, height: adSize.size.height)
            }

            // Audio control bar with playback information and loop toggle
            AudioControlBar()
        }
        // Measure the available width (excludes safe-area insets) for the adaptive banner
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { width in
            adWidth = width
        }
    }
}

#Preview {
    ContentView()
}
