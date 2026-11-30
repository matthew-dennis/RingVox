//
//  AdManager.swift
//  RingVox
//
//  Holds the app's ad configuration.

import Foundation

/// Central place for ad configuration.
final class AdManager {
    /// The ad unit ID for the banner ad.
    /// This is Google's test ID for *adaptive* banners; replace it with your own
    /// banner ad unit ID before release (regular banner ad units serve adaptive sizes).
    let adUnitID = "ca-app-pub-3940256099942544/2435281174"

    static let shared = AdManager()

    private init() {}
}
