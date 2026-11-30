# SoundboardTemplate — To Do

Work top to bottom: each section unblocks the next.

## 0. Checkpoint

- [x] Commit the current work (ad layout + adaptive banner, playback rewrite, control bar, playing-tile highlight, `.gitignore`, this TODO)
- [x] Add a `.gitignore` for Xcode (`xcuserdata/`, `DerivedData/`, `.DS_Store`) and untrack `SoundboardTemplate.xcodeproj/xcuserdata/`

## 1. Release blockers

These can stop App Store approval or cut ad revenue.

- [ ] **GDPR consent:** call Google's consent SDK (UMP, already installed) before loading ads; ads are limited or don't serve in the EU/UK/Switzerland without it
- [ ] **Tracking prompt (ATT):** request it when the app becomes active (`scenePhase == .active`), ideally through UMP's flow, instead of a 1-second timer in `App.init`
- [ ] **Minimum iOS version:** lower `IPHONEOS_DEPLOYMENT_TARGET` from 26.2 (17 or 18 is typical)
- [ ] **Info.plist cleanup:** remove unused `NSPhotoLibraryUsageDescription`, `NSPhotoLibraryAddUsageDescription`, and the `App-Prefs`/`prefs` URL schemes
- [ ] **Privacy manifest:** remove the UserDefaults and file-timestamp API declarations the app's own code doesn't use
- [ ] **Placeholders:** replace the `example.com` links and the App Store ID in Settings
- [ ] **Ad IDs:** replace the test `GADApplicationIdentifier` (Info.plist) and the adaptive-banner test unit ID (`AdManager.swift`) with real ones
- [ ] **Ad placement:** decide whether the edge-to-edge banner touching the tiles and controls is acceptable under AdMob's accidental-click policy

### Check on a real iPhone

- [ ] A phone call or Siri during a looping sound shows as paused, then resumes
- [ ] Unplugging headphones pauses playback
- [ ] Music from another app keeps playing until you tap a sound
- [ ] Tap haptics feel right
- [ ] Turning loop on/off mid-sound works by ear

## 2. Data model

- [ ] Replace `sound_1…sound_32.mp3` + `"Sound \(index)"` with one list of sounds (`sounds.json` or a `Sound` struct array): file name, display name, emoji/SF Symbol, color/category
- [ ] Have the grid, tiles, control bar and share/save read from that list (remove the hard-coded `numberOfButtons = 32`)
- [ ] Move app-level settings into one config file: app title (currently duplicated in header and splash), links, ad unit IDs

## 3. Visual refresh

- [ ] **Card grid:** 10–12pt gaps, 16pt margins, rounded corners (~18pt) instead of edge-to-edge squares with hairlines
- [ ] **Sound identity:** emoji or SF Symbol centered on each tile, name below; a palette of 6–8 harmonious colors; names wrap to 2 lines and shrink to fit
- [ ] **Native title bar:** `NavigationStack` with a large title that collapses on scroll; gear in the toolbar
- [ ] **Accent color:** define a brand color in `AccentColor` and use it for tiles, progress, Repeat and links instead of system blue
- [ ] **Dark mode & contrast:** deeper tile shades in dark mode; white text on tiles at ≥4.5:1 contrast
- [ ] **Control bar material:** use the system bar/thin material background instead of solid white
- [ ] **Remove the splash screen:** show the grid immediately with a matching launch screen; the ad loads into its reserved space
- [ ] **Reorder the bottom of the screen:** grid → control bar → ad, so the controls sit next to the content they act on

## 4. Features & polish

- [ ] **Long-press hint:** one-time TipKit tip ("Press and hold a sound for more options")
- [ ] **Settings → About:** rename, use an ⓘ icon, show the app version, use `requestReview` for Rate This App, add a "Privacy choices" row (needed for UMP)
- [ ] **Favorites** section at the top
- [ ] **Search** (`.searchable`) once sounds have real names
- [ ] Larger accessibility text sizes: check tiles and control bar don't clip

## 5. Code cleanup

- [ ] `SoundFileManager`: save and share both copy to the same temp filename (`tmp/sound_N.mp3`) — use unique temp names
- [ ] `SoundFileManager`: remove the unused `from viewController:` parameter and `SoundFileError.photoLibraryAccessDenied`
- [ ] Find the root view controller in one helper instead of three copies (`connectedScenes.first…windows.first`)
- [ ] `SoundboardGridView`: drop the redundant `shareableURL = nil` / `pendingRingtoneIndex = nil` resets and the 0.3s `asyncAfter` hacks
- [ ] `BannerAdView`: remove the unused `onAdLoaded` callback
- [ ] `AdManager.isAdLoaded` doubles as "splash can dismiss" — goes away with the splash removal
- [ ] Remove dead `#available(iOS 14.5, *)` branches in `PrivacyManager` (once the deployment target is set)
- [ ] Replace `NavigationView` with `NavigationStack` (Settings, ringtone instructions)
- [ ] Wrap debug `print` calls so they don't ship in release builds
- [ ] Consider Swift 6 language mode (currently `SWIFT_VERSION = 5.0`)
- [ ] Add a README explaining how to customize the template (sounds list, config, ad IDs)
- [ ] Add unit tests for `SoundManager`'s playback state (play, stop, tap-to-stop, repeat, pause/resume)
