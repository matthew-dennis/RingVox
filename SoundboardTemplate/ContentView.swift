//
//  ContentView.swift
//  SoundboardTemplate
//
//  Created by Matthew Dennis on 12/26/25.
//
//  This is the main content view of the app, containing the header, soundboard grid, and banner ad.

import SwiftUI

/// The main content view that serves as the root of the app's user interface.
/// It arranges the header, soundboard grid, and banner ad in a vertical stack.
struct ContentView: View {
    /// Reference to AdManager to get the ad unit ID
    @ObservedObject private var adManager = AdManager.shared
    
    var body: some View {
        // Vertical stack with no spacing between elements
        VStack(spacing: 0) {
            // Header area with app title and settings button
            HeaderView()
            
            // Scrollable grid of sound buttons
            SoundboardGridView()
            
            // Audio control bar with playback information and loop toggle
            AudioControlBar()
        }
    }
}

#Preview {
    ContentView()
}
