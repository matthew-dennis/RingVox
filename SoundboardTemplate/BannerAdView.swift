//
//  BannerAdView.swift
//  SoundboardTemplate
//
//  This file contains the SwiftUI wrapper for displaying Google AdMob banner ads.
//  It bridges UIKit's GADBannerView to work within SwiftUI views.

import SwiftUI
import GoogleMobileAds

/// A SwiftUI view that displays a Google AdMob banner advertisement.
/// This struct conforms to UIViewRepresentable to bridge UIKit's GADBannerView into SwiftUI.
struct BannerAdView: UIViewRepresentable {
    /// The AdMob ad unit ID used to identify which ad to display.
    /// This should be replaced with your actual ad unit ID in production.
    let adUnitID: String

    /// The banner size. Use an anchored adaptive size so the ad fills the available width.
    let adSize: AdSize

    /// Optional callback when ad finishes loading
    var onAdLoaded: (() -> Void)?
    
    /// Creates and configures the UIKit banner view for display in SwiftUI.
    /// - Parameter context: The context provided by SwiftUI for the view representation.
    /// - Returns: A configured GADBannerView ready to display ads.
    func makeUIView(context: Context) -> BannerView {
        // Create a banner view at the requested (adaptive) size
        let banner = BannerView(adSize: adSize)
        
        // Set the ad unit ID that identifies which ad to load
        banner.adUnitID = adUnitID
        
        // Set up the coordinator as the delegate to receive ad loading callbacks
        // The coordinator is created by makeCoordinator() and provided via context
        banner.delegate = context.coordinator
        
        // Get root view controller to properly present the ad
        // The banner needs a view controller to handle ad interactions
        if let rootViewController = getRootViewController() {
            banner.rootViewController = rootViewController
        } else {
            // Log warning if root view controller is not available
            // The ad won't load properly without a root view controller
            print("⚠️ BannerAdView: Root view controller not available. Ad may not load properly.")
        }
        
        // Load the ad request to fetch and display the advertisement
        banner.load(Request())
        return banner
    }
    
    /// Updates the banner view when SwiftUI state changes.
    /// Attempts to set rootViewController if it wasn't available initially.
    /// - Parameters:
    ///   - uiView: The banner view to update.
    ///   - context: The context provided by SwiftUI.
    func updateUIView(_ uiView: BannerView, context: Context) {
        // Width changed (e.g. rotation): resize the banner; the SDK reloads it at the new size
        if !isAdSizeEqualToSize(size1: uiView.adSize, size2: adSize) {
            uiView.adSize = adSize
        }

        // If rootViewController is still nil, try to set it again
        // This handles cases where the window wasn't ready during makeUIView
        if uiView.rootViewController == nil {
            if let rootViewController = getRootViewController() {
                uiView.rootViewController = rootViewController
                // Try loading the ad again now that we have a view controller
                uiView.load(Request())
                print("✅ BannerAdView: Root view controller set successfully on update")
            }
        }
    }
    
    /// Tells SwiftUI the banner's size is exactly the requested ad size.
    /// Without this, SwiftUI uses the banner's intrinsic size, which can be wider
    /// than the screen and makes the ad overflow and get clipped.
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: BannerView, context: Context) -> CGSize? {
        adSize.size
    }

    /// Creates the coordinator for managing ad delegate callbacks
    func makeCoordinator() -> Coordinator {
        Coordinator(onAdLoaded: onAdLoaded)
    }
    
    /// Attempts to get the root view controller from the current window scene.
    /// - Returns: The root view controller if available, nil otherwise.
    private func getRootViewController() -> UIViewController? {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene else {
            return nil
        }
        
        // Try to get rootViewController from the first window
        if let rootViewController = windowScene.windows.first?.rootViewController {
            return rootViewController
        }
        
        // Fallback: try to get from key window (for older iOS versions)
        if let keyWindow = windowScene.windows.first(where: { $0.isKeyWindow }),
           let rootViewController = keyWindow.rootViewController {
            return rootViewController
        }
        
        return nil
    }
    
    /// Coordinator class to handle BannerViewDelegate callbacks
    class Coordinator: NSObject,    BannerViewDelegate {
        var onAdLoaded: (() -> Void)?
        
        init(onAdLoaded: (() -> Void)?) {
            self.onAdLoaded = onAdLoaded
        }
        
        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            print("✅ BannerAdView: Ad loaded successfully")
            onAdLoaded?()
            // Notify AdManager that ad is loaded
            AdManager.shared.isAdLoaded = true
        }
        
        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            print("❌ BannerAdView: Failed to load ad - \(error.localizedDescription)")
            // Even if ad fails, we should still dismiss splash screen after a timeout
            // Set a timeout to dismiss splash screen if ad doesn't load
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                if !AdManager.shared.isAdLoaded {
                    print("⚠️ BannerAdView: Ad loading timeout, dismissing splash screen anyway")
                    AdManager.shared.isAdLoaded = true
                }
            }
        }
    }
}
