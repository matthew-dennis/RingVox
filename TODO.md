# RingVox — To Do

**The app:** ringtones that sound like you. Make your phone announce callers *your* way — in your voice, a robot's or a chipmunk's, over any tone. Two taps to set. No subscription, no annoying ads.
- **Create (the center of the app):** name-announcer ringtones ("It's Mom, pick up!" in a system voice, optionally over a tone), voice effects (chipmunk, deep, robot, echo, reverse), record or import audio, trim and fade to under 30 seconds
- **Tones:** a small library of 18 polished tones — used under announcers and as ready-made ringtones, text tones and alarms. **No soundboard, no sound packs**
- **Ringtones:** iOS 26's native **Use as Ringtone** (share sheet, files under 30 seconds), with a Save to Files fallback and help
- **Content:** shipped tones are **public domain only** (CC0 and US government audio) or self-made, with a record kept for every file
- **Money:** one quiet banner + opt-in rewarded ads (permanently unlock premium voices, effects and tones) + one-time "Remove ads". **Never** interstitials, app-open ads or subscriptions
- One app, listed under **Music**, general audience, minimum **iOS 26**

**Versions:** every item is tagged **[v1.0]** (needed to launch), **[v1.1]** (first update) or **[later]**. Don't build v1.1 items before v1.0 ships.

**Build order for v1.0** (sections can run in parallel where noted)
1. Decisions in section 1
2. **Create + ringtones first** (sections 4–5) — the differentiator; test early on a real iPhone
3. Tones library, rewarded ads and Remove ads (sections 3, 6, 7)
4. Visual refresh, onboarding and polish (sections 9–10)
5. Code cleanup (section 12) — **last**, once the features are built, so nothing is cleaned up twice
6. Release blockers and submission (sections 2, 11)
- Tone sourcing (section 1) and launch marketing prep can run alongside the coding at any time

**Git workflow**
- One branch per section (e.g. `create`, `tones`)
- One commit per checked item, made as soon as it's done and verified; tightly linked items can share a commit (e.g. consent + tracking prompt)
- When the section is done: fast-forward `main`, delete the branch, push from GitKraken
- Tag the commit whenever a build goes to the App Store (e.g. `v1.0.0`)

## 0. Checkpoint

- [x] Commit the current work (ad layout + adaptive banner, playback rewrite, control bar, playing-tile highlight, `.gitignore`, this TODO)
- [x] Add a `.gitignore` for Xcode (`xcuserdata/`, `DerivedData/`, `.DS_Store`) and untrack `SoundboardTemplate.xcodeproj/xcuserdata/`

## 1. Decisions & content

### Decide first

- [x] **[v1.0] Confirm the v1.0 scope:** confirmed
  - **v1.0:** name-announcer ringtones (incl. announcer over a tone), voice effects, record/import/trim, Use as Ringtone + fallback, tones library (18 tones), banner + rewarded ads + Remove ads, onboarding, visual refresh basics
  - **v1.1:** general layering (recordings over tones), favorites/search in My Sounds, on-device phrase suggestions, retention features
  - **Later:** widgets/Control Center, Siri & Shortcuts, more tones
  - Why effects and rewarded ads are in v1.0: effects are cheap to build and, with the announcer, make the "make your own" pitch strong for the market and App Review (4.3); rewarded ads are the main revenue lever (~10–20× banner earnings per view) and are opt-in, so they fit "no annoying ads"
  - **Dropped:** the soundboard and sound packs (decided 2026-11-30) — they diluted "ringtones that sound like you", were the biggest content cost and slowed launch; the soundboard category is saturated and no direct competitor needs it
- [ ] ⚠️ **[v1.0] EU trader status (Digital Services Act):** a monetized app counts as a "trader", which requires publishing an address, phone number and email on EU App Store listings; without a declared status the app isn't available in the EU. Decide whether to publish as an individual (your personal details) or set up an LLC/business entity first (**deferred — must be settled before submitting to App Store Connect**)
- [x] **[v1.0] Name:** **RingVox** (ring + vox, Latin for "voice"), with a descriptive App Store subtitle — working listing name **"RingVox: Name & Voice Ringtones"**. Checked against the App Store: no app by that name; nearest are RingVoice and RocketVox (business phone apps). Rejected after checks: Callout, Hollr, Hark, VoxTone, Voxie (conflicts); Announcy (Shopify app); Ringcast, Tonebot, VoxRing (clear, but RingVox preferred)
- [ ] **[v1.0] Trademark search:** search the USPTO trademark database for "RINGVOX" and close spellings (RingVoice, Ring Vox) in software (class 9/42) and telecom (class 38); note Amazon's "RING" marks — if anything conflicts, fall back to VoxRing or Tonebot
- [ ] **[v1.0] Reserve the name:** create the app record in App Store Connect (needs the developer account and the final bundle ID) to claim "RingVox"
- [ ] **[v1.0] Domain & handles:** register a matching domain (for the support page and privacy policy) and social handles (TikTok, Instagram, YouTube) for demo videos
- [ ] **[v1.0] Look:** app icon and visual style for RingVox (no other brands' names, logos or characters). **Colors decided (2026-12-01)** — remaining: an icon in coral to match
  - **Brand accent: coral** — light `#D2441F`, dark `#FF6E4D`. Used for primary buttons, the selected tab, links, the cursor and the waveform. White text on it in light mode (~4.6:1), near-black in dark mode. (The brighter `#E8502E` is only ~3.7:1 on white — too light for text)
  - **Effect colors** (light / dark): None gray `#6E6E73` / `#AEAEB2`, Robot teal `#0F7F7A` / `#3FD1C2`, Chipmunk amber `#9A6A00` / `#FFC53D`, Deep violet `#6A4BD6` / `#A894FF`, Echo sky blue `#1C6FBF` / `#5AB0FF`, Reverse magenta `#B42A86` / `#FF6FC8`. All light shades ≥4.5:1 on white; selected chips fill with the effect color (white text in light mode, black in dark)
  - **System colors:** Apple's own green (success), orange (warning) and red (**delete only**, always with the word "Delete" and a confirmation, since it's close to coral); gray lock icon for locked items — no extra "premium" color
  - **Neutrals:** iOS system backgrounds, grays and text colors
  - **Rules:** coral means "your next action" and appears nowhere else; effect colors only color effect chips and a styled sound's waveform; keep effect colors away from coral's family (no oranges, reds or salmon); always pair a color with an icon and a name (color-blind users)
- [x] **[v1.0] Screen structure:** **three tabs:** **Create** (announcer, effects, record/import; the app opens here), **Tones** (the tones library: preview, use under a voice, set as ringtone) and **My Sounds** (the user's creations)
- [x] **[v1.0] Creation flow design:** **finalized** — three screens, defaults preselected so typing a name and tapping Preview works immediately; one primary button per screen
  - **Write:** a **name field** ("Mom") plus **template chips** — e.g. "{name} is calling", "{name}, pick up!", "Boss alert: {name}" — with free text still available; voice picker (free voices first, locked ones marked); Preview. Below: "or use your own voice" → **Record** / **Import**
  - **Own audio:** Record or Import → **Trim** (to the best part, under 30 seconds) → the same **Style** screen
  - **Style:** effect (None, Robot, Chipmunk, Deep free; Echo, Reverse ad-unlock) and **tone underneath**; **fixed mix** — the tone is automatically ducked under the voice (no balance slider in v1.0; revisit with v1.1 layering); previews automatically on every change; "Watch an ad to unlock" appears at the locked item
  - **Set:** saved to My Sounds → **Set as ringtone** (primary; share sheet with a "tap Use as Ringtone" hint), Save to Files, Send to a friend, Edit, Make another
- [ ] **[v1.0] First 10 seconds = the announcer:** the first screen, onboarding, screenshots and preview video show "type a name → hear it → it's your ringtone"
- [x] **[v1.0] Pitch:** **"Ringtones that sound like you. Make your phone announce callers *your* way — in your voice, a robot's or a chipmunk's, over any tone. Two taps to set. No subscription, no annoying ads."** Why this wording: iOS's built-in **Announce Calls** already has Siri say the caller's name for free, so the pitch is about *how* it's said (your words, your voice or a fun voice, a tone underneath), not *that* it's said
- [x] **[v1.0] App Review "why this app" (Guideline 4.3):** drafted in `AppStore/AppStoreText.md` — subtitle, promotional text, description and App Review notes, describing v1.0 features only; finalize against the real build before submission
- [ ] **[v1.0] Competitors to watch:** **Personalized Ringtones** (AI-written scripts, 11 voices, own recording, music underneath, per-contact; $2.99 + credits, "Data Not Collected"), **Voice Changer AI Sound Effects** (TTS, 30+ effects, background mixer, recording; $4.99/week), **Ringtone AI Studio** (AI TTS voice styles; one-time $4.99), **LittyTone** (~6.8K ratings, video-to-ringtone + AI voice; weekly subscriptions); iOS's **Announce Calls** (Siri, free). Recheck before launch
- [x] **[v1.0] Personal Voice feasibility:** **not feasible for ringtones.** Apps can request permission to *speak* with a user's Personal Voice (iOS 17+), but saving it to a file isn't supported: the system logs "Cannot use AVSpeechSynthesizerBufferCallback with Personal Voices, defaulting to output channel", including for `write(_:toBufferCallback:)` (Apple Developer Forums report, 2023, no workaround). This looks like a deliberate safeguard against voice cloning, so don't work around it (e.g. re-recording the speaker). **The "your own voice" promise is covered by recording yourself saying the phrase** (section 5), with effects
- [ ] **[later] Personal Voice recheck:** the evidence is a 2023 report; on a real iPhone with Personal Voice set up, try rendering one phrase to a file on the current iOS — if Apple has opened it up, revisit (can't be tested in Simulator)
- [x] **[v1.0] Tone list:** **18 tones** (working titles; 6 free, 12 unlock with an ad)
  - **Ringtones** (melodic, good under a voice): Morning Chime *(free)*, Marimba Bounce *(free)*, Retro Arcade *(free)*, Soft Bells, Lo-fi Pluck, Synth Pulse, Music Box, Steel Drum
  - **Text and alert tones** (short): Ping *(free)*, Bubble Pop *(free)*, Glass Ding, Bell Tap, Blip Blip, Soft Knock
  - **Fun:** Boing *(free)*, Fanfare, Sci-fi Beeps, Drumroll
- [x] **[v1.0] Unlock plan:** **balanced** — free: 4 voices, 4 effects (None, Robot, Chipmunk, Deep) and about a third of the tones; one ad permanently unlocks each of the rest (extra voices, Echo, Reverse, the other tones)
- [x] **[v1.0] Pricing:** "Remove ads" is a one-time **$2.99** (about $2.54 after Apple's 15% small-business commission; matches the closest competitor's $2.99 entry price)
- [x] **[v1.0] Privacy stance for ads:** **ask, then respect it** — Google's consent form where required (EU/UK/Switzerland) and Apple's tracking prompt; personalized ads only for people who allow it, non-personalized for everyone else. The listing will show "Data Used to Track You"; AdMob collects some data either way, so "Data Not Collected" isn't possible

### Content (can run in parallel with coding)

- [x] **[v1.0] Sourcing rules (Guideline 5.2):** adopted and written down in `Content/README.md` — only public-domain or self-made audio
  - CC0 (e.g. Freesound's CC0 filter) — prefer reputable uploaders; skip anything that sounds like a movie/TV/game/brand sound
  - US government works (e.g. NASA, NOAA, National Park Service) — check each file's credit for third-party material; no agency logos or implied endorsement
  - Music must be public domain in **both** composition and recording (or record/synthesize your own performance)
  - Self-made tones (synthesized or recorded by you) — you own them outright
  - Not allowed: "free" sites with custom licenses (e.g. Pixabay forbids standalone redistribution), CC BY-NC, recognizable jingles/sound trademarks
- [ ] **[v1.0] License records:** fill in `Content/licenses.csv` (pre-filled with the 18 launch tones) and save proof screenshots in `Content/proof/` as each tone is sourced
- [x] **[v1.0] Content pipeline:** written in `Content/README.md` — find → check license → record in `licenses.csv` → save proof → edit → export M4A → add to the app
- [ ] **[v1.0] Edit for ringtones:** trim every tone to under 30 seconds, clean start/end, short fades, consistent loudness; tones meant to sit under a voice should leave room for speech; export as M4A (AAC)
- [ ] **[v1.0] Content volume:** the 18 tones in the tone list, sourced, edited and recorded
- [ ] **[later] More tones:** add tones occasionally (e.g. seasonal) if usage shows demand
- [x] **[v1.0] Replace the placeholder sounds:** `sound_1…sound_32.mp3` removed (no verified source); only sourced tones will ship

## 2. Release blockers

These can stop App Store approval or cut ad revenue.

### App & project setup

- [ ] **[v1.0] App icon:** the `AppIcon` set has no images (uploads are rejected without one) — add a 1024×1024 icon with dark and tinted variants, or an Icon Composer icon
- [ ] **[v1.0] iPad & landscape:** the target supports iPad and landscape, but the layout is untested there. Either make it work or limit to iPhone portrait (supporting iPad also requires iPad screenshots)
### Rename to RingVox

- [x] **[v1.0] Xcode project:** project, workspace, target, scheme, source folder (`RingVox/`) and app entry point (`RingVoxApp`) renamed; old-name references removed from code and project files; builds and runs
- [x] **[v1.0] Bundle ID:** **`com.compiledfromsource.RingVox`** (permanent once the app is uploaded to App Store Connect)
- [x] **[v1.0] Display name:** shows as **RingVox** under the app icon (follows the target name)
- [x] **[v1.0] Open the new workspace:** use `RingVox.xcworkspace` from now on; the old `SoundboardTemplate` workspace is removed from Xcode's recent projects
- [x] **[v1.0] GitHub repository:** renamed `SoundboardTemplate` → `RingVox` (github.com/matthew-dennis/RingVox); GitHub redirects the old URL
- [x] **[v1.0] Local remote URL:** `origin` now points at `https://github.com/matthew-dennis/RingVox.git` (verified)
- [x] **[v1.0] Local folder:** renamed on disk to `~/Developer/github.com/matthew-dennis/RingVox` (reopen the repo in GitKraken from the new path if it still shows the old one)
- [x] **[v1.0] Claude Code memory:** moved to the new folder path (git workflow, product strategy), with the new locations noted
- [x] **[v1.0] In-app text:** the header says **RingVox** (the splash, which also showed it, has since been removed)
- [x] **[v1.0] Type and file names:** `SoundboardGridView` → `SoundGridView`; "soundboard" removed from code comments. the grid, `SoundButton` and `AudioControlBar` were later removed with the soundboard UI (section 12)
- [ ] **[v1.0] AdMob:** register the app in AdMob as **RingVox** with the new bundle ID to get the real app ID and ad unit IDs (feeds the Ad IDs item below)
- [ ] **[v1.0] App Store Connect:** create the app record as **RingVox** with `com.compiledfromsource.RingVox` (same as "Reserve the name" in section 1)
- [ ] **[later] Old build data:** optionally delete Xcode's old `SoundboardTemplate-…` folder in DerivedData to free space

### Release identity

- [ ] **[v1.0] Version and build number:** set for the first release (e.g. 1.0 / 1)
- [ ] **[v1.0] Minimum iOS version:** keep iOS 26 (Use as Ringtone needs it); confirm `IPHONEOS_DEPLOYMENT_TARGET` is 26.0 rather than 26.2 unless a 26.2 API is needed
- [ ] **[v1.0] Export compliance:** add `ITSAppUsesNonExemptEncryption = NO` to Info.plist so each upload doesn't ask
- [ ] **[v1.0] Build toolchain:** keep building with Xcode 26 / iOS 26 SDK (required for uploads since April 28, 2026)

### Code & config

- [ ] **[v1.0] GDPR consent:** call Google's consent SDK (UMP, already installed) before loading ads; ads are limited or don't serve in the EU/UK/Switzerland without it
- [ ] **[v1.0] Tracking prompt (ATT):** request it when the app becomes active (`scenePhase == .active`), ideally through UMP's flow, instead of a 1-second timer in `App.init`; personalized ads only when allowed
- [ ] **[v1.0] Info.plist cleanup:** remove unused `NSPhotoLibraryUsageDescription`, `NSPhotoLibraryAddUsageDescription`, and the `App-Prefs`/`prefs` URL schemes; add `NSMicrophoneUsageDescription` (recording for ringtones and voice effects) — ✓ `NSMicrophoneUsageDescription` added (2026-12-03); the photo permissions and URL schemes are still to remove
- [ ] **[v1.0] Privacy manifest:** remove the UserDefaults and file-timestamp API declarations the app's own code doesn't use (re-add any that later code needs)
- [ ] **[v1.0] Placeholders:** replace the `example.com` links and the App Store ID in Settings
- [ ] **[v1.0] Ad IDs:** replace the test `GADApplicationIdentifier` (Info.plist) and the adaptive-banner and rewarded test unit IDs (`AdManager.swift`) with real ones
- [ ] **[v1.0] Audience & ad content:** decide the age rating (likely 9+ or 12+ — fun-voice ringtone apps attract teens), set AdMob's maximum ad content rating to match
- [ ] **[v1.0] No impersonation:** announcer presets and effect names must not imitate real people or celebrities ("sounds like [famous person]")
- [ ] **[v1.0] Analytics & crash reports:** use App Store Connect Analytics and Xcode Organizer crash reports (free, no extra data collection); if feature usage data is needed, add a privacy-friendly service (e.g. TelemetryDeck) and declare it in the privacy details
- [x] **[v1.0] Ad placement:** checked against AdMob's banner guidance (keep banners clear of navigation/menu bars, don't sandwich between content and navigation, reserve a fixed space, never float). The banner is anchored at the bottom below the tab bar, in its own fixed slot, separated by a divider. The iOS 26 floating tab bar already leaves ~22pt above the divider; an extra 10pt gap was tried and removed as too large (AdMob asks for "sufficient separation" and a non-clickable border, with no fixed size)
- [ ] **[v1.0] Watch for accidental clicks after launch:** if AdMob shows Confirmed Click or an unusually high click rate, move the banner further from the tab bar

## 3. Tones library

- [ ] **[v1.0]** Tones model (`tones.json` or a `Tone` struct): file, display name, group, icon, free/rewarded, source/license reference (the old `sound_1…32` placeholders and grid are already removed)
- [ ] **[v1.0] Tones tab:** a simple grouped list — tap to preview, "Set as ringtone", "Use under a voice" (opens Create with the tone selected); no soundboard features
- [ ] **[v1.0]** Tone picker in Create's Style step reads from the same library
- [ ] **[v1.0]** Locked state for rewarded-unlock tones (preview, then "Watch an ad to unlock")
- [ ] **[v1.0]** Move app-level settings into one config file: app title, links, ad unit IDs, product IDs
- [ ] **[v1.0]** Credits screen listing tone sources (good practice even for CC0; required if any attribution is ever needed)

## 4. Ringtones

- [x] **[v1.0] Set as Ringtone flow:** share the sound as an M4A under 30 seconds with a clear file name, so the share sheet shows **Use as Ringtone** — **built (2026-12-01):** Set screen's "Set as ringtone" opens the share sheet with the file named after the phrase (e.g. "Boss is calling"); **Use as Ringtone** appears; also from My Sounds' bell button
- [ ] **[v1.0] Fallback & instructions:** "Use as Ringtone" is reported as hit and miss — add a **Save to Files** action, and rewrite the ringtone instructions (the old `InitialRingtoneInstructionsView` was removed with the soundboard UI) for the iOS 26 steps plus the fallback (Files → Share → More → Use as Ringtone); mention text tones and alarms (Settings → Sounds & Haptics) — **partly done (2026-12-01):** Save to Files on the Set screen, a one-line "tap Use as Ringtone" hint and a fallback note (Files → Share → Use as Ringtone); full instructions/help screen still to do
- [ ] **[v1.0] One for each contact:** encourage and explain per-contact ringtones (iOS doesn't let apps assign them — guide the user: Contacts → contact → Edit → Ringtone), in the app and the listing
- [ ] **[v1.0] Help & support:** an FAQ/help page ("Use as Ringtone doesn't appear", "how to set a text tone or contact ringtone") and a support email, linked from About

## 5. Create

- [x] **[v1.0] Core test built** (debug-only: flask button in the Create tab's toolbar, or "Open core test" → `CoreTestView`): phrase → system voice → effect → self-made chime underneath → M4A → share sheet. In the simulator: renders a 2.6s stereo AAC file, the share sheet offers **Use as Ringtone** and **Save to Files**, and Use as Ringtone hands off to Settings
- [x] **[v1.0] Core test on a real iPhone** (2026-12-01, free Personal Team signing):
  - **Rendering:** works, about 1 second — fast enough to preview on every change in Style
  - **Use as Ringtone:** works; the ringtone appears in Settings → Sounds & Haptics → Ringtone and plays correctly there
  - **Effects:** None, Chipmunk and Deep are passable; **Robot sounds like a normal voice with heavy static** — needs a rework (see Voice effects)
  - **Voice quality:** premium sounds only slightly less robotic than default — no required download step (see Voice quality)
  - **Keyboard:** covers the Render button in the core test — the Write screen needs Return = Done, drag to dismiss and a Done button above the keyboard
- [ ] **[v1.0] Ring on a real incoming call:** have someone call the iPhone with the RingVox ringtone set (the Settings preview already plays it correctly)
- [x] **[v1.0] Novelty voices:** **offer all of them** (decided 2026-12-01 after trying them on the iPhone). They're Apple's built-in character voices (e.g. Zarvox, Trinoids, Whisper, Bad News, Good News, Bells, Cellos) — installed on every iPhone, no download or licensing needed. Detect them at run time (`isNoveltyVoice`) rather than hard-coding names, since Apple can change the set; show them as a "Fun voices" group in the voice picker; locked or free per the unlock plan
- [ ] **[v1.0] Remove the core test screen** (or keep it debug-only) before release
- [x] **[v1.0] Name-announcer ringtones:** type a name and pick a template chip ("{name} is calling", "{name}, pick up!", "Boss alert: {name}"…) or write free text, choose a system voice, optionally place it over a tone (fixed mix: the tone is ducked under the voice automatically), and render it to an M4A on device (`AVSpeechSynthesizer.write`); saved to My Sounds — **built end to end (2026-12-01):** Write → Style → Set, saved to My Sounds
- [ ] **[v1.0] Voice quality:** ✓ default voice and picker built (best quality, then Apple's modern voices before the old Mac voices like Fred, for the phone's region). Default to the **best-quality installed voice that matches the phone's language and region** (e.g. en-US, not the alphabetically first en-GB voice). Premium is only slightly better than default on device, so **no required download step** — at most an optional hint in the voice picker ("Sounds a bit robotic? Download a more natural voice in Settings"). Compete on phrases, effects, tones and your own voice, not voice realism
- [ ] **[v1.0] Voice effects:** apply effects to announcers, recordings and imports — chipmunk/deep (pitch), robot, echo, reverse — with live preview (**all six built for announcers**, 2026-12-01; recordings and imports still to come). **Chipmunk** first used a pitch shift, which sounded robotic on the iPhone; now a tape-style speed-up with a speed slider in the debug core test. **1.8× confirmed by ear on the iPhone (2026-12-01)** as the default (`VoiceDSP.chipmunkSpeed`, ≈10 semitones higher), rendered offline with `AVAudioEngine`; save as a new sound. **Robot rebuilt with ring modulation** instead of the distortion preset, which only added static. First version (50 Hz sine, light resonance) sounded more robotic on the iPhone but not enough; then made stronger and tunable with **sliders in the debug core test**. **Tuned by ear on the iPhone (2026-12-01) and baked into `RobotSettings.standard`:** 60 Hz hum, 0 buzz (smooth sine), 0.70 metal, 10 ms, 0.40 crunch. **Echo on long clips:** its tail is faded out early so the ringtone stays under 30 s instead of failing (2026-12-03)
- [x] **[v1.0] Record:** record voice with the microphone (permission prompt with a clear reason), then Trim → the same Style screen (effects, tone underneath) — **built (2026-12-03):** Create → "Record your own voice" → Record screen (big record button, timer, live level meter, stops itself at 30 s, mic permission with a clear reason and an Open Settings fallback if denied) → Trim → the same Style and Set. **Verified on the iPhone (2026-12-03):** permission prompt, instant start, timer and level meter, 30 s auto-stop, leaving mid-recording, then Trim → Style → Set → Use as Ringtone
- [x] **[v1.0] Import:** pick DRM-free audio from Files (document picker), copy into the app, then Trim → Style — **built (2026-12-03):** Create → "Import an audio file" → Files picker (any audio type) → copied into the app, checked readable (copy-protected files show a clear message) → Trim (name prefilled from the file name) → Style → Set; shows as "Imported". Checked in the simulator with a 53 s file; **verified on the iPhone (2026-12-03)** with a short Voice Memo and a ~35 s clip: import, trim, sliding selection, Style, Set, Use as Ringtone
- [x] **[v1.0] Trim & fade editor:** waveform with start/end handles, enforce the 30-second limit, fade in/out, preview, rename — **built for recordings (2026-12-03):** waveform with draggable start/end handles (kept part in coral, rest dimmed), 0.5–29 s kept, automatic 30 ms fades, play selection with a playhead, name field; VoiceOver can adjust the handles. Used by imports too; for long files, dragging one handle pushes the other along and the kept part can be dragged to slide it (2026-12-03)
- [ ] **[v1.0] My Sounds tab:** the user's creations — play, rename, delete, edit, share, Set as ringtone; stored in the app's Documents folder — **basic list built (2026-12-01):** newest first, play (effect-colored button), set as ringtone, swipe to delete; files in Documents/My Sounds with a JSON index. **Verified on the iPhone (2026-12-03):** list, play/stop, bell → Use as Ringtone, delete, and sounds survive quitting the app. **Rename and edit built (2026-12-03):** swipe left or long-press a ringtone → Rename (renames the file too, so the share sheet and Settings show the new name), Edit (reopens it in Style with its voice/phrase or trimmed audio, effect and tone; saving makes a new version, e.g. "Mom is calling 2", and keeps the original), Set as ringtone, Delete (system red, always asks "Delete …?" first; a full swipe opens the same confirmation, like Messages, 2026-12-03; **delete confirmation and full swipe verified on the iPhone 2026-12-03**). Each saved sound now stores a recipe (and recordings/imports a copy of the trimmed audio in My Sounds/Sources) — sounds saved before this can be renamed but not edited. **Rename and edit verified on the iPhone (2026-12-03)**
- [ ] **[v1.0] Playback:** reuse the existing playback engine (one sound at a time, interruption and headphone handling) for previews, Tones and My Sounds; the soundboard-only parts (repeat mode, now-playing control bar) are optional — keep only what previews need
- [ ] **[v1.1] Layering:** mix any recording or import over a tone with a volume balance control, rendered to one file under 30 seconds (the announcer-over-tone case ships in v1.0)
- [ ] **[v1.1] Phrase suggestions:** on iOS 26 devices with Apple Intelligence, suggest funny phrases on device (Foundation Models framework) — free and private, closes the gap with competitors' AI-written scripts

## 6. Rewarded ads

*Ad policy: one quiet banner + opt-in rewarded ads only — never interstitials or app-open ads.*

- [ ] **[v1.0] Watch an ad to unlock:** a rewarded ad permanently unlocks a premium voice, effect or tone (per the unlock plan in section 1), shown right at the locked item
- [ ] **[v1.0]** Rewarded ad unit in AdMob (test ID during development, real ID before release); preload the next ad so the button responds instantly
- [ ] **[v1.0]** Only show the "Watch ad" option when an ad is loaded; handle failures gracefully
- [ ] **[v1.0]** Decide whether rewarded ads stay available (opt-in) for users who bought "Remove ads", and keep it consistent
- [ ] **[v1.0]** Store rewarded unlocks locally; make sure they don't block Remove ads or Restore Purchases

## 7. In-app purchases (StoreKit 2)

- [ ] **[v1.0]** "Remove ads" product, purchase flow, entitlement check, and listening for transaction updates
- [ ] **[v1.0] Restore Purchases** button (required by App Review for non-consumables)
- [ ] **[v1.0]** Hide the banner and its space when "Remove ads" is owned
- [ ] **[v1.0]** StoreKit configuration file for local testing; test in the sandbox via TestFlight
- [ ] **[v1.0]** App Store Connect: Paid Apps agreement, tax and banking set up; create the "Remove ads" product with a review screenshot

## 8. Discovery & retention

- [ ] **[v1.0]** Keep Create playful (quick phrases, announcer and effect variations) so it's fun beyond a one-time ringtone change
- [ ] **[v1.1] Favorites & search** in My Sounds and Tones
- [ ] **[v1.1] Free tone of the week** and an opt-in notification when new tones arrive
- [ ] **[later] Seasonal tones and phrases** (Halloween, holidays) as reasons to return
- [ ] **[later] Home Screen widget / Control Center button** to play a favorite sound
- [ ] **[later] Siri & Shortcuts** (App Intents)

## 9. Visual refresh

- [ ] **[v1.0] Tab bar & navigation:** Create / Tones / My Sounds with `NavigationStack` and native large titles; settings in the toolbar — skeleton done (placeholder screens, gear opens Settings); fills in as each screen is built
- [ ] **[v1.0] Create screens:** build the Write → Style → Set screens from the mockup; one primary button per screen
  - [x] **Write** (2026-12-01): name field, template chips (5 templates + "Write your own"), voice picker (Recommended for the phone's region, Fun voices, Other English accents; tapping a voice selects it and plays the phrase — samples are rendered to a file first, with a short spinner, so no voice cuts off the caller's name; **verified on the iPhone 2026-12-03**), Preview + "Next: style it" in a bottom bar, inline hints instead of disabled buttons, keyboard Done/drag to dismiss; the tab bar and banner stay behind the keyboard
  - [x] **Style** (2026-12-01): preview card (phrase, voice, effect, tone, length) with a play button and a **waveform in the effect's color** that fills in as it plays; effect chips in their colors and icons (None, Robot, Chipmunk, Deep, Echo, Reverse); tone underneath (No tone / Chime until the Tones library exists); re-renders and plays on every change; "Next: save it". Not yet: ad-locked effects (section 6), more tones (section 3)
  - [x] **Set** (2026-12-01): saves to My Sounds automatically (no duplicates when going back and forward), preview card with waveform, **Set as ringtone** (primary, with the Use as Ringtone hint), Save to Files, Send to a friend, Make another (back to Write, voice kept); Edit = the back button. **Verified on the iPhone (2026-12-03):** all of the above, including Use as Ringtone listing it in Settings under the phrase's name
- [ ] **[v1.0] Lists:** Tones and My Sounds as clean grouped lists with play and "Set as ringtone" actions (replaces the soundboard grid)
- [ ] **[v1.0] Accent color:** ✓ `AccentColor` set to coral with Any/Dark appearances (`#D2441F` / `#FF6E4D`, see Look in section 1), applied with `.tint` at the app root (the build setting alone left controls blue). ✓ Effect colors added to the asset catalog (`EffectNone` … `EffectReverse`, light and dark) and `AccentForeground` for text on accent/effect fills. Remaining: check every screen uses them instead of system blue
- [ ] **[v1.0] Dark mode & contrast:** check every screen in dark mode; text at ≥4.5:1 contrast
- [x] **[v1.0] Remove the splash screen:** removed (`SplashScreenView` deleted); the main screen shows as soon as the app starts, and the banner loads into its reserved space
- [x] **[v1.0] Banner placement:** content first, ad at the bottom, never covering controls — one shared adaptive banner below the tab bar, with a divider (see Ad placement in section 2)

## 10. Onboarding & polish

- [ ] **[v1.0] Onboarding:** a short first-run guide — make a name-announcer ringtone, then Share → Use as Ringtone — skippable and shown once
- [ ] **[v1.0] Hints:** one-time TipKit tips where useful (e.g. "Make one for each contact")
- [ ] **[v1.0] Settings → About:** rename, use an ⓘ icon, show the app version, use `requestReview` for Rate This App, add "Privacy choices" (UMP), "Restore Purchases", "Help" and "Credits" rows
- [ ] **[v1.0]** Larger accessibility text sizes: check screens don't clip; VoiceOver labels on every control

## 11. Testing & App Store submission

### Check on a real iPhone

- [ ] **[v1.0] Use as Ringtone** appears and works for tones, announcer, effect, recorded and imported sounds; the Save to Files fallback works; the 30-second limit is enforced
- [ ] **[v1.0]** Announcer voice quality holds up (enhanced/premium voices) compared with competitors
- [ ] **[v1.0]** A phone call or Siri during a preview shows as paused, then resumes
- [ ] **[v1.0]** Unplugging headphones pauses playback
- [ ] **[v1.0]** Music from another app keeps playing until you preview a sound
- [ ] **[v1.0]** Tap haptics feel right
- [ ] **[v1.0] Launch time:** in the simulator (debug build) the blank launch screen showed for ~2–6s before the first frame; measure on a real iPhone with a release build, and profile startup (e.g. Mobile Ads SDK start, sound loading) if it takes more than about a second
- [ ] **[v1.0]** Share and Save to Files work end to end
- [ ] **[v1.0]** Remove ads and Restore Purchases work in the sandbox
- [ ] **[v1.0]** Rewarded ad unlocks content only after the ad completes; dismissing early gives no reward
- [ ] **[v1.1]** Layered sounds work end to end

### App Store Connect

- [ ] **[v1.0] Category:** Music (primary); consider Entertainment as secondary
- [ ] **[v1.0] Privacy policy URL** (required) that covers AdMob's data collection, consent and the tracking prompt, the Remove ads purchase, and microphone use (recordings stay on device)
- [ ] **[v1.0] App Privacy details ("nutrition label"):** declare what AdMob collects, including **tracking** (identifiers used for personalized ads when the user allows it); add purchase history if applicable; keep it consistent with `PrivacyInfo.xcprivacy`
- [ ] **[v1.0] Age rating questionnaire:** answer all questions, including the newer ones (new descriptors must be completed by January 12, 2027)
- [ ] **[v1.0] Metadata:** name, subtitle, description and support URL; lead with announcer + effects; no other brands' names; mention "free, no subscription" and the one-time Remove ads
- [ ] **[v1.0] Screenshots:** 6.9" iPhone (and 13" iPad if iPad stays supported) — announcer first, then voice effects, tones underneath, and the ringtone flow
- [ ] **[v1.0] App Review notes:** explain the announcer and effects, the ringtone flow (iOS 26 Use as Ringtone), recording/import, the ads and Remove ads, that all shipped tones are public domain or self-made (records available), and what makes the app different
- [ ] **[v1.0] TestFlight:** run a beta build on real devices before submitting
- [ ] **[v1.0] Accessibility Nutrition Labels** (optional): declare supported features like VoiceOver and Dark Mode
- [ ] **[v1.0]** Tag the submitted commit (e.g. `v1.0.0`)

### Getting found (launch & growth)

- [ ] **[v1.0] Lead with the differentiators:** iOS already covers the basics — Voice Memos can record, trim and "Use as Ringtone", and Siri's Announce Calls says caller names — so screenshots, preview video and the first screen show what iOS can't: **custom announcer phrases, fun voices, your own voice with effects, tones underneath**
- [ ] **[v1.0] Listing matches the version (Guideline 2.3):** screenshots and description show only features in the submitted build
- [ ] **[v1.0] Keywords:** target less contested phrases ("name ringtone", "voice ringtone", "funny ringtone", "caller announcer", "contact ringtone") rather than only "ringtone maker"; stay about ringtones, not "voice changer"
- [ ] **[v1.0] App preview video** (15–30s) opening with "type a name → hear it → it's your ringtone", then effects
- [ ] **[v1.0] Short demo videos** for TikTok/Reels/Shorts ("I made my phone announce my mom")
- [ ] **[v1.0] Apple Search Ads:** decide (probably not at launch — banner income per user rarely covers the cost of acquiring each user)
- [ ] **[v1.0] Review prompt timing:** call `requestReview` after a successful ringtone set or announcer creation, not at launch
- [ ] **[v1.1] Product page optimization:** test screenshots/icon variants in App Store Connect

## 12. Code cleanup

*Do this section last, after the features are built (see Build order).*


- [x] **[v1.0]** Remove soundboard-only code that the new design doesn't use: grid, tiles, now-playing bar, header, old instructions and placeholder sounds removed. `SoundManager` still has repeat mode — trim it when previews are built
- [ ] **[v1.0]** `SoundFileManager`: save and share both copy to the same temp filename — use unique temp names
- [ ] **[v1.0]** `SoundFileManager`: remove the unused `from viewController:` parameter and `SoundFileError.photoLibraryAccessDenied`
- [ ] **[v1.0]** Find the root view controller in one helper instead of three copies (`connectedScenes.first…windows.first`)
- [x] **[v1.0]** `SoundGridView` (removed with the grid): drop the redundant `shareableURL = nil` / `pendingRingtoneIndex = nil` resets and the 0.3s `asyncAfter` hacks (or remove with the grid)
- [x] **[v1.0]** `BannerAdView`: removed the unused `onAdLoaded` callback
- [x] **[v1.0]** `AdManager.isAdLoaded` removed with the splash; `AdManager` now only holds ad configuration
- [ ] **[v1.0]** Remove dead `#available(iOS 14.5, *)` branches in `PrivacyManager`
- [ ] **[v1.0]** Replace `NavigationView` with `NavigationStack` (Settings — the old ringtone instructions screen was removed)
- [ ] **[v1.0]** Wrap debug `print` calls so they don't ship in release builds
- [ ] **[later]** Consider Swift 6 language mode (currently `SWIFT_VERSION = 5.0`)
- [ ] **[v1.0]** Add a README explaining how to add tones, record sources, configure the app and set ad/product IDs
- [ ] **[v1.0]** Unit tests for playback state, rewarded-unlock/entitlement logic and the 30-second trim rule
