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
/// A divider marks a clear, non-tappable border between the ad and the tab bar
/// above it (AdMob's accidental-click guidance: keep banners clear of navigation
/// and menu bars). The iOS 26 floating tab bar already leaves its own margin
/// above the divider, so no extra gap is added.
struct AdaptiveBanner: View {
    /// Available width, measured by the parent. Nothing is shown until it's known.
    let width: CGFloat

    var body: some View {
        if width > 0 {
            let adSize = currentOrientationAnchoredAdaptiveBanner(width: width)
            VStack(spacing: 0) {
                Divider()
                // Explicit width: the banner's own intrinsic size can be wider than the
                // screen (e.g. a 728pt creative), which would otherwise stretch the layout
                BannerAdView(adUnitID: AdManager.shared.adUnitID, adSize: adSize)
                    .frame(width: width, height: adSize.size.height)
            }
            .accessibilityElement(children: .contain)
        }
    }
}
