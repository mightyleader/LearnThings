# Technical fixes before App Store submission

Audit baseline: Copilot worktree branch `mightyleader-feature-roadmap-plan` (iOS, iPadOS, tvOS and watchOS targets, dark mode partly done). Static review only; nothing here has been built or run. Re-check each item against the current code before acting, as line numbers drift.

Work on the feature branch, one commit per numbered item. Priority: P0 = will block or break submission, P1 = strongly recommended, P2 = cleanup.

## P0

### 1. Deployment targets
- `project.pbxproj` sets iOS 26.0 and tvOS 27.0 on the app target (project level is iOS 18 / tvOS 26). watchOS is 10.0.
- Goal: the lowest OS versions that still build and behave. `Color.resolve(in:)` (used in `LearningPalette.adaptedForDarkMode`), two-parameter `onChange`, `focusEffectDisabled` and `isFocusEffectEnabled` need iOS/tvOS 17 and watchOS 10, so **17.0 / 17.0 / 10.0** is the likely floor.
- Set `IPHONEOS_DEPLOYMENT_TARGET`, `TVOS_DEPLOYMENT_TARGET` and `WATCHOS_DEPLOYMENT_TARGET` consistently at project and target level (remove conflicting overrides). Build all three, fix availability errors, use `#available` fallbacks only where cheap. Test on an iOS 17 runtime.

### 2. App icon alpha channel
- The 1024px iOS icons (Default, Dark, TintedLight) in `AppIcon.appiconset` all have an alpha channel. App Store Connect rejects iOS icons with alpha. Check the tvOS layered icon sources too. The Watch 1024 icon is fine.
- Re-export without alpha (flatten onto an opaque background).
- Delete the stray duplicate `iOS Icon Master-iOS-Default-40@3x 1.png` if nothing references it.
- Verify with Xcode's Validate App.

### 3. Watch app packaging
- **Decision made: the Watch app stays separate and installable without the iPhone app.** Do not embed it in the iOS target.
- Current setup already matches this: standalone target (`INFOPLIST_KEY_WKWatchOnly = YES`, bundle id `cocoadelica.co.uk.Learning-Things.watchkitapp`) with no embed phase or dependency. Keep it that way.
- Needed for release: its own App Store Connect app record (the bundle id must be registered; confirm the `.watchkitapp` suffix is what you want as a standalone ID, since a watch-only app doesn't require it), its own listing (name, description, watch screenshots, privacy policy URL, age rating, App Privacy answers) and its own `PrivacyInfo.xcprivacy`.
- Confirm there is no iOS companion dependency (`WKCompanionAppBundleIdentifier` must not be set) and that the Watch target bundles everything it needs (`LetterWords.txt`, `LetterColors.txt`, assets, and any shared Swift files via target membership), since it can't rely on the iPhone app.
- Version and build numbers are independent of the iOS app, so keep them tracked separately.

### 4. Privacy manifest
- Add `PrivacyInfo.xcprivacy` to the app target (and the Watch target) declaring `NSPrivacyAccessedAPICategoryUserDefaults` with reason `CA92.1` (`@AppStorage` / `UserDefaults` store voice settings). No tracking, no collected data, empty tracking domains.
- Check for other required-reason APIs before finalising; none appear to be used.

### 5. Speech and audio session
- No `AVAudioSession` is configured anywhere, so speech follows the ringer/silent switch and may not play over other audio.
- iOS has no public API to read the ringer switch state, so it can't be polled. The fix is to set the category to `.playback` (optionally `.duckOthers`) and activate the session before the first utterance. That plays regardless of the switch. Do this in `LetterSpeaker` on iOS, iPadOS and tvOS; on watchOS set `.playback` too and verify audible output on a real watch.
- Add an `AVSpeechSynthesizerDelegate` so preview/speaking state is driven by `didFinish`/`didCancel` rather than polling `isSpeaking`.
- Stop speech on interruption (`AVAudioSession.interruptionNotification`) and when `scenePhase` leaves `.active`.

### 6. Logging
- 13 `print()` calls (`LetterSpeaker`, including a dump of every voice at launch, `LetterCard`, `LearningPalette`). Replace with `os.Logger` at `.debug` or wrap in `#if DEBUG`. Remove the voice-list dump.

## P1

### 7. Accessibility
- Only ~7 accessibility modifiers across the app. Add labels, hints and button traits to every grid tile, mode card, poster item, colour swatch, shape symbol, number-dot display and the Random reveal control. Use `accessibilityElement(children: .combine)` on composite tiles (e.g. "Letter A, apple").
- Dynamic Type: replace fixed `.font(.system(size:))` with scaled values (`@ScaledMetric` or text styles) for sidebar/list text, buttons and labels. Large display glyphs in detail views can stay fixed. Check the largest accessibility size on iPhone and iPad.
- Honour Reduce Motion for focus scale/animation effects.
- tvOS: confirm every focusable element has a label; test with VoiceOver.

### 8. Dark mode and theming
- Dark mode is partly done (`adaptedForDarkMode(_:)` used in several views) but ~15 hard-coded `Color.white`, `.black` and `Color(red:green:blue:)` uses remain (e.g. `ModeSelectionView`, content-view backgrounds, focus highlight `Color(red: 0.87, green: 0.94, blue: 1.0)`).
- Introduce semantic colours (asset catalog colour sets or a `Theme` enum) for screen background, tile background, focus highlight, primary/secondary text and the "off" badge, and replace every literal. Route all content colours (grids, posters, sidebar previews, Random, Watch) through `adaptedForDarkMode`.
- `adaptedForDarkMode` resolves against a fresh `EnvironmentValues()` on every render; cache per (colour, scheme).
- Check contrast for all 26 letter colours, 11 number colours, shapes and named colours on both backgrounds (pale colours on white, e.g. `#73FDEA`, `#FFD932`, `#88FA4E`; dark ones on black, e.g. `#000000`, `#004D80`). Test tvOS, iPad, iPhone and Watch in both modes plus Increase Contrast.

### 9. Timers and lifecycle
- 9 `Timer.scheduledTimer` auto-play timers live in views as `@State`. Move to one shared auto-play helper (`Task.sleep` or `.task(id:)`) that cancels on disappear and when `scenePhase` is not `.active`. Confirm nothing fires after leaving a mode or backgrounding.

### 10. Minimal tests
- Add a unit-test target covering `LetterCard.samples` (26 cards, fallbacks for missing/malformed text files), `NumberCard`, `RandomPrompt` (never repeats the previous, excludes grey/black/white, answer text), `ColourCard` labels and `adaptedForDarkMode`. Cheap protection for the refactors below.

## P2: cleanup and debt

### 11. Split `ContentView.swift` (~1,590 lines)
It holds `ContentView`, `LetterContentView`, `NumberContentView` and the whole iPad UI (`IPadLearningView`, poster grids, iPad detail views, `IPadRandomPromptView`). Move each into its own file under `Views/` and `Views/iPad/`. No behaviour change; build after each move.

### 12. De-duplicate
- Letter/Number/Shape/Colour content, grid and detail views repeat the same grid-navigation maths, auto-play and focus code. Extract a shared navigator/auto-play controller and a card protocol (`id`, spoken label, colour). Do this after tests exist.

### 13. Project hygiene
- Remove the `(null) in Resources` entries from the Resources build phase; confirm `LetterColors.txt`/`LetterWords.txt` are bundled for every target that needs them.
- `SWIFT_VERSION = 5.0`: move towards Swift 6 or enable strict-concurrency warnings and fix them.
- Align naming: project "Learning Things", folder "Learn Letters", display name. Set `CFBundleDisplayName`.
- Delete or rewrite stale `ARCHITECTURE.md` / `IMPLEMENTATION_NOTES.md`; remove the stub `OrientationManager` if unused; update README to cover iOS, iPadOS, tvOS and watchOS.
- Move user-facing strings into a String Catalog now (localisation is next): mode names, spoken phrases ("is for"), accessibility labels. Don't translate yet.

## Verification checklist
- Clean build of every scheme: iOS (iPhone and iPad), tvOS, watchOS (simulator and device).
- Archive each (the Watch app as its own archive), then Validate App (icons, privacy manifest, device families).
- Manual: small and large iPhone, iPad portrait/landscape/split view, Apple TV remote, Watch; light and dark; VoiceOver; largest Dynamic Type; silent switch on; backgrounding during auto-play.
- Instruments: Leaks and Time Profiler during auto-play on a real device.

## Backlog (after the urgent items)

- **Random mode: remove the text label** without noticeably changing the layout (e.g. hide it but keep its space). The aim is to encourage the child to name what they've learnt in the other sections. Check every platform that has Random mode. Decide at the time whether the tap-to-reveal answer stays, and keep a VoiceOver label.
