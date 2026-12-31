# Outstanding technical work

None of this blocks the first release.

## Before or during release

- Try on real devices: silent switch, a call or Siri while a card is speaking, Siri Remote swipe, installing the Watch app without the iPhone app.
- Check VoiceOver, the largest text sizes and Increase Contrast before claiming any accessibility labels in App Store Connect.
- Try the minimum OS versions (iOS 17, tvOS 17, watchOS 10).

## After release

- Split `ContentView.swift`: move the TV letters and numbers screens and the iPad views into their own files, with no change in behaviour.
- Merge the remaining near-identical letter, number, shape and colour screens, keeping the iPad interface distinct from iPhone.
- Remove `Utilities/OrientationManager.swift` if it is still unused.
- Move towards Swift 6 concurrency checking.

## Localisation

- Move user-facing strings into a String Catalog.
- Letter content is English-specific: each language needs its own alphabet, words, spoken phrases and voice.

Unit tests were deliberately left out. Revisit if merging the screens causes regressions.
