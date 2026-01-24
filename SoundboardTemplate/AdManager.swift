//
//  AdManager.swift
//  SoundboardTemplate
//
//  Manages ad loading state to coordinate with splash screen dismissal.

import SwiftUI
import Combine
import GoogleMobileAds

/// Observable object that tracks ad loading state
class AdManager: ObservableObject {
    /// Indicates whether the ad has finished loading
    @Published var isAdLoaded = false
    
    /// The ad unit ID for the banner ad
    let adUnitID = "ca-app-pub-3940256099942544/2934735716"
    
    static let shared = AdManager()
    
    private init() {}
}
