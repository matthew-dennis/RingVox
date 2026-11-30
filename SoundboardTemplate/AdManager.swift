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
    
    /// The ad unit ID for the banner ad.
    /// This is Google's test ID for *adaptive* banners; replace it with your own
    /// banner ad unit ID before release (regular banner ad units serve adaptive sizes).
    let adUnitID = "ca-app-pub-3940256099942544/2435281174"
    
    static let shared = AdManager()
    
    private init() {}
}
