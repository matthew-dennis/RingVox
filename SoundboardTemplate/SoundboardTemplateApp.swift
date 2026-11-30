//
//  SoundboardTemplateApp.swift
//  SoundboardTemplate
//
//  Created by Matthew Dennis on 12/26/25.
//
//  This is the main app entry point that initializes the app and sets up required services.

import SwiftUI
import GoogleMobileAds

/// The main app struct that serves as the entry point for the application.
@main
struct SoundboardTemplateApp: App {
    /// Controls whether the splash screen is currently displayed.
    @State private var showSplash = true
    /// Reference to AdManager to observe ad loading state
    @ObservedObject private var adManager = AdManager.shared
    
    /// Initializes the app and sets up required services.
    init() {
        // Initialize Google Mobile Ads SDK
        // This must be called before displaying any ads
        MobileAds.shared.start(completionHandler: nil)
        
        // Request tracking permission after a short delay
        // This ensures the app is fully loaded before showing the ATT (App Tracking Transparency) prompt
        // A 1 second delay gives the UI time to render before the permission dialog appears
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            PrivacyManager.shared.requestTrackingPermission()
        }
    }
    
    /// Defines the app's scene structure.
    var body: some Scene {
        WindowGroup {
            ZStack {
                // Main content is always mounted so the banner ad inside it
                // starts loading immediately, hidden behind the splash screen
                ContentView()
                    .zIndex(0)

                if showSplash {
                    // Splash covers the content (and its ad) until the ad loads or times out
                    SplashScreenView(isActive: $showSplash)
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .onAppear {
                // Start loading ads immediately (they're hidden behind splash screen)
                // The ad will be loaded in the hidden overlay above
                
                // Fallback: Dismiss splash screen after maximum wait time (5 seconds)
                // This ensures the app doesn't get stuck if ad fails to load
                DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) {
                    if showSplash {
                        print("⚠️ Splash screen timeout, dismissing anyway")
                        AdManager.shared.isAdLoaded = true
                    }
                }
            }
            .onChange(of: adManager.isAdLoaded) { oldValue, newValue in
                // Dismiss splash screen when ad finishes loading
                if newValue && showSplash {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        showSplash = false
                    }
                }
            }
        }
    }
}
