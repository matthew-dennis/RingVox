//
//  AdaptiveBanner.swift
//  RingVox
//
//  A full-width anchored adaptive banner for a given width.

import SwiftUI
import GoogleMobileAds

/// Full-width banner ad. Asks Google for the anchored adaptive size that matches
/// `width` and reserves exactly that height. The parent measures the width
/// (an empty view can't reliably measure itself).
///
/// A divider and a non-tappable gap separate the ad from the tab bar above it,
/// so a thumb reaching for a tab doesn't hit the ad (AdMob's accidental-click
/// guidance: keep banners clear of navigation and menu bars).
struct AdaptiveBanner: View {
    /// Available width, measured by the parent. Nothing is shown until it's known.
    let width: CGFloat

    /// Empty space between the divider and the ad.
    private static let gap: CGFloat = 10

    var body: some View {
        if width > 0 {
            let adSize = currentOrientationAnchoredAdaptiveBanner(width: width)
            VStack(spacing: 0) {
                Divider()
                // Explicit width: the banner's own intrinsic size can be wider than the
                // screen (e.g. a 728pt creative), which would otherwise stretch the layout
                BannerAdView(adUnitID: AdManager.shared.adUnitID, adSize: adSize)
                    .frame(width: width, height: adSize.size.height)
                    .padding(.top, Self.gap)
            }
            .accessibilityElement(children: .contain)
        }
    }
}
