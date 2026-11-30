# RingVox — To Do

**The app:** ringtones that sound like you. Make your phone announce callers *your* way — in your voice, a robot's or a chipmunk's, over any tone. Two taps to set. No subscription, no annoying ads.
- **Make your own (the center of the app):** name-announcer ringtones ("It's Mom calling!" in a system voice, optionally over a tone), voice effects (chipmunk, deep, robot, echo, reverb, reverse), record or import audio, trim and fade to under 30 seconds
- **Sound packs:** themed public-domain sounds that play like a soundboard; any sound can be a ringtone
- **Ringtones:** iOS 26's native **Use as Ringtone** (share sheet, files under 30 seconds), with a Save to Files fallback
- **Content:** shipped sounds are **public domain only** (CC0 and US government audio) or self-made, with a record kept for every file
- **Money:** one quiet banner + opt-in rewarded ads (unlock premium effects, voices and sounds) + one-time purchases (Remove ads; premium packs in v1.1). **Never** interstitials, app-open ads or subscriptions
- One app, listed under **Music**, general audience, minimum **iOS 26**

**Versions:** every item is tagged **[v1.0]** (needed to launch), **[v1.1]** (first update) or **[later]**. Don't build v1.1 items before v1.0 ships.

**Build order for v1.0** (sections can run in parallel where noted)
1. Decisions in section 1 (name, screen structure, creation flow, v1.0 scope, trader status)
2. **Make your own + ringtones first** (sections 4–5) — the differentiator; test early on a real iPhone
3. Packs model, rewarded ads and Remove ads (sections 3, 6, 7)
4. Visual refresh, onboarding and polish (sections 9–10)
5. Release blockers and submission (sections 2, 11)
- Content sourcing (section 1) and launch marketing prep can run alongside the coding at any time

**Git workflow**
- One branch per section (e.g. `make-your-own`, `sound-packs`)
- One commit per checked item, made as soon as it's done and verified; tightly linked items can share a commit (e.g. consent + tracking prompt)
- When the section is done: fast-forward `main`, delete the branch, push from GitKraken
- Tag the commit whenever a build goes to the App Store (e.g. `v1.0.0`)

## 0. Checkpoint

- [x] Commit the current work (ad layout + adaptive banner, playback rewrite, control bar, playing-tile highlight, `.gitignore`, this TODO)
- [x] Add a `.gitignore` for Xcode (`xcuserdata/`, `DerivedData/`, `.DS_Store`) and untrack `SoundboardTemplate.xcodeproj/xcuserdata/`

## 1. Decisions & content

### Decide first

- [ ] ⚠️ **[v1.0] Confirm the v1.0 scope:**
  - **v1.0:** name-announcer ringtones (incl. announcer over a tone), voice effects, record/import/trim, Use as Ringtone + fallback, packs model with 2–3 packs, banner + rewarded ads + Remove ads, onboarding, visual refresh basics
  - **v1.1:** general layering (recordings over tones), premium packs (paid), favorites/search, retention features
  - **Later:** widgets/Control Center, Siri & Shortcuts
  - Why effects and rewarded ads are in v1.0: effects are cheap to build and, with the announcer, make the "make your own" pitch strong for the market and App Review (4.3); rewarded ads are the main revenue lever (~10–20× banner earnings per view) and are opt-in, so they fit "no annoying ads"
- [ ] ⚠️ **[v1.0] EU trader status (Digital Services Act):** a monetized app counts as a "trader", which requires publishing an address, phone number and email on EU App Store listings; without a declared status the app isn't available in the EU. Decide whether to publish as an individual (your personal details) or set up an LLC/business entity first (**deferred — must be settled before submitting to App Store Connect**)
- [x] **[v1.0] Name:** **RingVox** (ring + vox, Latin for "voice"), with a descriptive App Store subtitle — working listing name **"RingVox: Name & Voice Ringtones"**. Checked against the App Store: no app by that name; nearest are RingVoice and RocketVox (business phone apps). Rejected after checks: Callout, Hollr, Hark, VoxTone, Voxie (conflicts); Announcy (Shopify app); Ringcast, Tonebot, VoxRing (clear, but RingVox preferred)
- [ ] **[v1.0] Trademark search:** search the USPTO trademark database for "RINGVOX" and close spellings (RingVoice, Ring Vox) in software (class 9/42) and telecom (class 38); note Amazon's "RING" marks — if anything conflicts, fall back to VoxRing or Tonebot
- [ ] **[v1.0] Reserve the name:** create the app record in App Store Connect (needs the developer account and the final bundle ID) to claim "RingVox"
- [ ] **[v1.0] Domain & handles:** register a matching domain (for the support page and privacy policy) and social handles (TikTok, Instagram, YouTube) for demo videos
- [ ] **[v1.0] Look:** app icon, accent color and visual style for RingVox (no other brands' names, logos or characters)
- [x] **[v1.0] Screen structure:** **decided — three tabs:** **Create** (announcer, effects, record/import; the app opens here), **Sounds** (packs soundboard) and **My Sounds** (the user's creations)
- [ ] **[v1.0] Creation flow design:** sketch the flow before building — type a name/phrase → pick a voice (and optional tone) → pick an effect → preview → save → Set as Ringtone
- [ ] **[v1.0] First 10 seconds = the announcer:** the first screen, onboarding, screenshots and preview video show "type a name → hear it → it's your ringtone"
- [x] **[v1.0] Pitch:** **"Ringtones that sound like you. Make your phone announce callers *your* way — in your voice, a robot's or a chipmunk's, over any tone. Two taps to set. No subscription, no annoying ads."** Why this wording: iOS's built-in **Announce Calls** already has Siri say the caller's name for free, so the pitch is about *how* it's said (your words, your voice or a fun voice, a tone underneath), not *that* it's said
- [ ] **[v1.0] App Review "why this app" (Guideline 4.3):** expand the pitch into 2–3 sentences for the description and App Review notes — custom announcer phrases, your own recorded voice with effects, tones underneath, sound packs, iOS 26 two-tap ringtones, no subscription
- [ ] **[v1.0] Competitors to watch:** **Ringtone AI Studio** (Jan 2026, AI text-to-speech ringtones with Robot/Funny/Deep voice styles, one-time $4.99 Pro — the closest direct competitor); iOS's **Announce Calls** (Siri, free); older talking-ringtone apps (AutoRingtone, Ringtone Wiz, Text to Speech Ringtone Maker) are dated or gone. Recheck before launch
- [x] **[v1.0] Personal Voice feasibility:** **not feasible for ringtones.** Apps can request permission to *speak* with a user's Personal Voice (iOS 17+), but saving it to a file isn't supported: the system logs "Cannot use AVSpeechSynthesizerBufferCallback with Personal Voices, defaulting to output channel", including for `write(_:toBufferCallback:)` (Apple Developer Forums report, 2023, no workaround). This looks like a deliberate safeguard against voice cloning, so don't work around it (e.g. re-recording the speaker). **The "your own voice" promise is covered by recording yourself saying the phrase** (section 5), with effects
- [ ] **[later] Personal Voice recheck:** the evidence is a 2023 report; on a real iPhone with Personal Voice set up, try rendering one phrase to a file on the current iOS — if Apple has opened it up, revisit (can't be tested in Simulator)
- [ ] **[v1.0] First packs:** choose 2–3 launch packs (e.g. Chimes, Retro, Funny Alerts, Nature, Space)
- [ ] **[v1.0] Unlock plan:** which effects, voices and sounds are free vs. rewarded-unlock (**decided: one ad unlocks an item permanently** — so offer plenty of unlockable items)
- [ ] **[v1.0] Pricing:** price for "Remove ads"
- [ ] **[v1.1] Pricing:** price for each premium pack (or an "all packs" bundle)

### Content (can run in parallel with coding)

- [ ] **[v1.0] Sourcing rules (Guideline 5.2):** only public-domain or self-made audio
  - CC0 (e.g. Freesound's CC0 filter) — prefer reputable uploaders; skip anything that sounds like a movie/TV/game/brand sound
  - US government works (e.g. NASA, NOAA, National Park Service) — check each file's credit for third-party material; no agency logos or implied endorsement
  - Music must be public domain in **both** composition and recording (or record/synthesize your own performance)
  - Self-made sounds (synthesized or recorded by you) — you own them outright
  - Not allowed: "free" sites with custom licenses (e.g. Pixabay forbids standalone redistribution), CC BY-NC, recognizable jingles/sound trademarks
- [ ] **[v1.0] License records:** for every sound, keep the source URL, license proof (screenshot of the CC0 badge or government source page) and download date
- [ ] **[v1.0] Content pipeline:** write down the steps from source to pack (find → check license → edit → normalize → export M4A → record in the license file)
- [ ] **[v1.0] Edit for ringtones:** trim every shipped sound to under 30 seconds, clean start/end, short fades, consistent loudness; export as M4A (AAC)
- [ ] **[v1.0] Content volume:** launch target (e.g. 60–100 polished sounds, including the tones used under announcers)
- [ ] **[v1.1] Content cadence:** a steady schedule for new packs
- [ ] **[v1.0] Replace the placeholder sounds:** `sound_1…sound_32.mp3` have no verified source — replace them with sourced sounds

## 2. Release blockers

These can stop App Store approval or cut ad revenue.

### App & project setup

- [ ] **[v1.0] App icon:** the `AppIcon` set has no images (uploads are rejected without one) — add a 1024×1024 icon with dark and tinted variants, or an Icon Composer icon
- [ ] **[v1.0] iPad & landscape:** the target supports iPad and landscape, but the layout is untested there. Either make it work or limit to iPhone portrait (supporting iPad also requires iPad screenshots)
- [ ] **[v1.0] Identity:** set the real bundle ID (currently `com.compiledfromsource.SoundboardTemplate`), display name **RingVox**, version and build number; replace "App Title" in the header and splash
- [ ] **[v1.0] Minimum iOS version:** keep iOS 26 (Use as Ringtone needs it); confirm `IPHONEOS_DEPLOYMENT_TARGET` is 26.0 rather than 26.2 unless a 26.2 API is needed
- [ ] **[v1.0] Export compliance:** add `ITSAppUsesNonExemptEncryption = NO` to Info.plist so each upload doesn't ask
- [ ] **[v1.0] Build toolchain:** keep building with Xcode 26 / iOS 26 SDK (required for uploads since April 28, 2026)

### Code & config

- [ ] **[v1.0] GDPR consent:** call Google's consent SDK (UMP, already installed) before loading ads; ads are limited or don't serve in the EU/UK/Switzerland without it
- [ ] **[v1.0] Tracking prompt (ATT):** request it when the app becomes active (`scenePhase == .active`), ideally through UMP's flow, instead of a 1-second timer in `App.init`
- [ ] **[v1.0] Info.plist cleanup:** remove unused `NSPhotoLibraryUsageDescription`, `NSPhotoLibraryAddUsageDescription`, and the `App-Prefs`/`prefs` URL schemes; add `NSMicrophoneUsageDescription` (recording for ringtones and voice effects)
- [ ] **[v1.0] Privacy manifest:** remove the UserDefaults and file-timestamp API declarations the app's own code doesn't use (re-add any that later code needs)
- [ ] **[v1.0] Placeholders:** replace the `example.com` links and the App Store ID in Settings
- [ ] **[v1.0] Ad IDs:** replace the test `GADApplicationIdentifier` (Info.plist) and the adaptive-banner and rewarded test unit IDs (`AdManager.swift`) with real ones
- [ ] **[v1.0] Audience & ad content:** decide the age rating (likely 9+ or 12+ — ringtone/funny-sound apps attract teens), set AdMob's maximum ad content rating to match, and check nothing in the packs pushes the rating higher
- [ ] **[v1.0] No impersonation:** announcer presets and effect names must not imitate real people or celebrities ("sounds like [famous person]")
- [ ] **[v1.0] Analytics & crash reports:** use App Store Connect Analytics and Xcode Organizer crash reports (free, no extra data collection); if feature usage data is needed, add a privacy-friendly service (e.g. TelemetryDeck) and declare it in the privacy details
- [ ] **[v1.0] Ad placement:** decide whether the edge-to-edge banner touching the tiles and controls is acceptable under AdMob's accidental-click policy

## 3. Sound packs (data model)

- [ ] **[v1.0]** Replace `sound_1…sound_32.mp3` + `"Sound \(index)"` with a packs model (`packs.json` or `Pack`/`Sound` structs): pack name, icon, color, free/rewarded/premium; each sound's file, display name, emoji/SF Symbol, source/license reference
- [ ] **[v1.0]** Have the grid, tiles, control bar and share/save read from that model (remove the hard-coded `numberOfButtons = 32`)
- [ ] **[v1.0]** Pack switcher in the UI (horizontal pack strip, segmented control, or sections)
- [ ] **[v1.0]** Locked state for rewarded-unlock content (preview, then "Watch an ad to unlock")
- [ ] **[v1.1]** Locked state for paid premium packs (preview, then buy or watch an ad)
- [ ] **[v1.0]** Move app-level settings into one config file: app title (currently duplicated in header and splash), links, ad unit IDs, product IDs
- [ ] **[v1.0]** Credits screen listing sources (good practice even for CC0; required if any attribution is ever needed)

## 4. Ringtones

- [ ] **[v1.0] Set as Ringtone flow:** share the sound as an M4A under 30 seconds with a clear file name, so the share sheet shows **Use as Ringtone**
- [ ] **[v1.0] Fallback & instructions:** "Use as Ringtone" is reported as hit and miss — add a **Save to Files** action, and rewrite the ringtone instructions (`InitialRingtoneInstructionsView`) for the iOS 26 steps plus the fallback (Files → Share → More → Use as Ringtone); mention text tones and alarms (Settings → Sounds & Haptics)
- [ ] **[v1.0] Help & support:** an FAQ/help page ("Use as Ringtone doesn't appear", "how to set a text tone or contact ringtone") and a support email, linked from About

## 5. Make your own

- [ ] **[v1.0] Name-announcer ringtones:** type a phrase ("Mom is calling"), choose a system voice, optionally place it over a tone, and render it to an M4A on device (`AVSpeechSynthesizer.write`); saved to My Sounds
- [ ] **[v1.0] Voice quality:** offer Apple's **enhanced/premium** system voices (prompt to download them if missing) — AI-voice competitors can sound better, so quality must hold up in the preview video
- [ ] **[v1.0] Voice effects:** apply effects to announcers, recordings and imports — chipmunk/deep (pitch), robot, echo, reverb, reverse — with live preview, rendered offline with `AVAudioEngine`; save as a new sound
- [ ] **[v1.0] Record:** record voice with the microphone (permission prompt with a clear reason), save to My Sounds
- [ ] **[v1.0] Import:** pick DRM-free audio from Files (document picker), copy into the app
- [ ] **[v1.0] Trim & fade editor:** waveform with start/end handles, enforce the 30-second limit, fade in/out, preview, rename
- [ ] **[v1.0] Storage:** keep user sounds in the app's Documents folder; delete and rename support
- [ ] **[v1.0]** User sounds can be played, shared and set as ringtones like built-in ones
- [ ] **[v1.1] Layering:** mix any recording or import over a tone with a volume balance control, rendered to one file under 30 seconds (the announcer-over-tone case ships in v1.0)

## 6. Rewarded ads

*Ad policy: one quiet banner + opt-in rewarded ads only — never interstitials or app-open ads.*

- [ ] **[v1.0] Watch an ad to unlock:** a rewarded ad unlocks a premium voice effect, announcer voice or sound (per the unlock plan in section 1)
- [ ] **[v1.0]** Rewarded ad unit in AdMob (test ID during development, real ID before release); preload the next ad so the button responds instantly
- [ ] **[v1.0]** Only show the "Watch ad" option when an ad is loaded; handle failures gracefully
- [ ] **[v1.0]** Decide whether rewarded ads stay available (opt-in) for users who bought "Remove ads", and keep it consistent
- [ ] **[v1.0]** Store rewarded unlocks locally; make sure they don't block purchases or Restore Purchases
- [ ] **[v1.1]** Offer "watch an ad" alongside buying a premium pack

## 7. In-app purchases (StoreKit 2)

- [ ] **[v1.0]** "Remove ads" product, purchase flow, entitlement check, and listening for transaction updates
- [ ] **[v1.0] Restore Purchases** button (required by App Review for non-consumables)
- [ ] **[v1.0]** Hide the banner and its space when "Remove ads" is owned
- [ ] **[v1.0]** StoreKit configuration file for local testing; test in the sandbox via TestFlight
- [ ] **[v1.0]** App Store Connect: Paid Apps agreement, tax and banking set up; create the "Remove ads" product with a review screenshot
- [ ] **[v1.1]** Premium pack products (one non-consumable per pack and/or an "all packs" bundle)

## 8. Discovery & retention

- [ ] **[v1.1] Favorites** across packs and My Sounds
- [ ] **[v1.1] Search** across all sounds
- [ ] **[v1.1] Free sound of the week:** a rotating free premium tone
- [ ] **[v1.1] Opt-in notification** when a new pack or sound of the week arrives
- [ ] **[v1.1] Seasonal packs** (Halloween, holidays) as reasons to return
- [ ] **[v1.0]** Keep "make your own" playful (announcer and effect variations) so it's fun beyond a one-time ringtone change
- [ ] **[later] Home Screen widget / Control Center button** to play a favorite sound
- [ ] **[later] Siri & Shortcuts** (App Intents) to play a sound by name

## 9. Visual refresh

- [ ] **[v1.0] Card grid:** 10–12pt gaps, 16pt margins, rounded corners (~18pt) instead of edge-to-edge squares with hairlines
- [ ] **[v1.0] Sound identity:** emoji or SF Symbol centered on each tile, name below; pack colors from a palette of 6–8 harmonious hues; names wrap to 2 lines and shrink to fit
- [ ] **[v1.0] Native title bar:** `NavigationStack` with a large title that collapses on scroll; settings in the toolbar
- [ ] **[v1.0] Accent color:** define a brand color in `AccentColor` and use it for progress, Repeat and links instead of system blue
- [ ] **[v1.0] Dark mode & contrast:** deeper tile shades in dark mode; white text on tiles at ≥4.5:1 contrast
- [ ] **[v1.0] Control bar material:** use the system bar/thin material background instead of solid white
- [ ] **[v1.0] Remove the splash screen:** show the first screen immediately with a matching launch screen; the ad loads into its reserved space
- [ ] **[v1.0] Reorder the bottom of the screen:** content → control bar → ad, so the controls sit next to the content they act on
- [ ] **[v1.0] Ringtone action on tiles:** make "Set as Ringtone" easy to reach (long-press menu now; consider a visible button on the playing sound)

## 10. Onboarding & polish

- [ ] **[v1.0] Onboarding:** a short first-run guide — make a name-announcer ringtone, then Share → Use as Ringtone — skippable and shown once
- [ ] **[v1.0] Long-press hint:** one-time TipKit tip ("Press and hold a sound to set it as your ringtone")
- [ ] **[v1.0] Settings → About:** rename, use an ⓘ icon, show the app version, use `requestReview` for Rate This App, add "Privacy choices" (UMP), "Restore Purchases", "Help" and "Credits" rows
- [ ] **[v1.0]** Larger accessibility text sizes: check screens and the control bar don't clip

## 11. Testing & App Store submission

### Check on a real iPhone

- [ ] **[v1.0] Use as Ringtone** appears and works for pack, announcer, effect, recorded and imported sounds; the Save to Files fallback works; the 30-second limit is enforced
- [ ] **[v1.0]** A phone call or Siri during a looping sound shows as paused, then resumes
- [ ] **[v1.0]** Unplugging headphones pauses playback
- [ ] **[v1.0]** Music from another app keeps playing until you tap a sound
- [ ] **[v1.0]** Tap haptics feel right
- [ ] **[v1.0]** Turning loop on/off mid-sound works by ear
- [ ] **[v1.0]** Share and Save sound work end to end
- [ ] **[v1.0]** Remove ads and Restore Purchases work in the sandbox
- [ ] **[v1.0]** Rewarded ad unlocks content only after the ad completes; dismissing early gives no reward
- [ ] **[v1.1]** Premium pack purchases and layered sounds work end to end

### App Store Connect

- [ ] **[v1.0] Category:** Music (primary); consider Entertainment as secondary
- [ ] **[v1.0] Privacy policy URL** (required) that covers AdMob's data collection, the tracking prompt, purchases and microphone use (recordings stay on device)
- [ ] **[v1.0] App Privacy details ("nutrition label"):** declare what AdMob collects (device ID, advertising data, product interaction, diagnostics) and that it's used for tracking/third-party advertising; add purchase history if applicable; keep it consistent with `PrivacyInfo.xcprivacy`
- [ ] **[v1.0] Age rating questionnaire:** answer all questions, including the newer ones (new descriptors must be completed by January 12, 2027)
- [ ] **[v1.0] Metadata:** name, subtitle, description and support URL; lead with announcer + effects; no other brands' names; mention "no subscription" and one-time purchases
- [ ] **[v1.0] Screenshots:** 6.9" iPhone (and 13" iPad if iPad stays supported) — announcer first, then voice effects, then packs and the ringtone flow
- [ ] **[v1.0] App Review notes:** explain the announcer and effects, the ringtone flow (iOS 26 Use as Ringtone), recording/import, the ads and Remove ads, that all shipped audio is public domain or self-made (records available), and what makes the app different
- [ ] **[v1.0] TestFlight:** run a beta build on real devices before submitting
- [ ] **[v1.0] Accessibility Nutrition Labels** (optional): declare supported features like VoiceOver and Dark Mode
- [ ] **[v1.0]** Tag the submitted commit (e.g. `v1.0.0`)

### Getting found (launch & growth)

- [ ] **[v1.0] Lead with the differentiators:** iOS already covers the basics — Voice Memos can record, trim and "Use as Ringtone", and Siri's Announce Calls says caller names — so screenshots, preview video and the first screen show what iOS can't: **custom announcer phrases, fun voices, your own voice with effects, tones underneath** (add layering and premium packs to the listing only when v1.1 ships)
- [ ] **[v1.0] Listing matches the version (Guideline 2.3):** screenshots and description show only features in the submitted build
- [ ] **[v1.0] Keywords:** target less contested phrases ("name ringtone", "voice ringtone", "funny ringtone", "caller announcer") rather than only "ringtone maker"; stay about ringtones, not "voice changer"
- [ ] **[v1.0] App preview video** (15–30s) opening with "type a name → hear it → it's your ringtone", then effects
- [ ] **[v1.0] Short demo videos** for TikTok/Reels/Shorts ("I made my phone announce my mom")
- [ ] **[v1.0] Apple Search Ads:** decide (probably not at launch — banner income per user rarely covers the cost of acquiring each user)
- [ ] **[v1.0] Review prompt timing:** call `requestReview` after a successful ringtone set or announcer creation, not at launch
- [ ] **[v1.1] Product page optimization:** test screenshots/icon variants in App Store Connect and adjust prices from sales data

## 12. Code cleanup

- [ ] **[v1.0]** `SoundFileManager`: save and share both copy to the same temp filename (`tmp/sound_N.mp3`) — use unique temp names
- [ ] **[v1.0]** `SoundFileManager`: remove the unused `from viewController:` parameter and `SoundFileError.photoLibraryAccessDenied`
- [ ] **[v1.0]** Find the root view controller in one helper instead of three copies (`connectedScenes.first…windows.first`)
- [ ] **[v1.0]** `SoundboardGridView`: drop the redundant `shareableURL = nil` / `pendingRingtoneIndex = nil` resets and the 0.3s `asyncAfter` hacks
- [ ] **[v1.0]** `BannerAdView`: remove the unused `onAdLoaded` callback
- [ ] **[v1.0]** `AdManager.isAdLoaded` doubles as "splash can dismiss" — goes away with the splash removal
- [ ] **[v1.0]** Remove dead `#available(iOS 14.5, *)` branches in `PrivacyManager`
- [ ] **[v1.0]** Replace `NavigationView` with `NavigationStack` (Settings, ringtone instructions)
- [ ] **[v1.0]** Wrap debug `print` calls so they don't ship in release builds
- [ ] **[later]** Consider Swift 6 language mode (currently `SWIFT_VERSION = 5.0`)
- [ ] **[v1.0]** Add a README explaining how to add packs, record sound sources, configure the app and set ad/product IDs
- [ ] **[v1.0]** Unit tests for `SoundManager`'s playback state, the rewarded-unlock/entitlement logic and the 30-second trim rule
