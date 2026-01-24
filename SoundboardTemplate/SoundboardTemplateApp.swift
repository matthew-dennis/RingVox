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
            ZStack(alignment: .bottom) {
                // Placeholder background to prevent blank space during transition
                // Positioned 52px from bottom to be above audio controls with small gap
                Rectangle()
                    .fill(Color(.systemBackground))
                    .frame(height: 50)
                    .padding(.bottom, 52)
                    .zIndex(0)
                    .opacity(showSplash ? 0 : (adManager.isAdLoaded ? 0 : 1))
                
                // Ad view - keep at full size (50px) so it can properly render
                // Positioned 52px from bottom to be above audio controls with small gap
                // Even during splash screen, it's at full size but hidden behind the splash
                BannerAdView(adUnitID: adManager.adUnitID)
                    .frame(height: 50)
                    .padding(.bottom, 52)
                    .opacity(showSplash ? 0 : 1.0)
                    .allowsHitTesting(!showSplash)
                    .zIndex(2)
                
                if showSplash {
                    // Show splash screen during initialization and ad loading
                    SplashScreenView(isActive: $showSplash)
                        .transition(.opacity)
                        .zIndex(3)
                        .background(Color(.systemBackground)) // Cover the ad area completely
                } else {
                    // Show main content after splash screen
                    ContentView()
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
