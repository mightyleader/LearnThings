# Learn Things

An offline flashcard app that helps young children learn letters, numbers, shapes and colours, on iPhone, iPad, Apple TV and Apple Watch. No accounts, adverts or data collection.

## Modes

- **Letters:** A to Z, each with a matching word
- **Numbers:** 0 to 10, with counting dots
- **Shapes:** 15 shapes, drawn in SwiftUI
- **Colours:** named colours
- **Random:** a surprise card with no written answer, so the child names what they see (not on Apple Watch)

## Platforms

| Platform | Layout | Moving between cards |
|---|---|---|
| iPhone | List of modes, then full-screen cards | Swipe either way, or tap to go forward |
| iPad | Sidebar with a grid of items for each mode | Swipe either way, or tap to go forward |
| Apple TV | Mode menu, grids and full-screen cards | Siri Remote swipe or click; Play/Pause for auto-play; Menu to go back |
| Apple Watch | List of modes, then cards | Digital Crown, swipe or tap |

iPhone, iPad and Apple TV speak the words, with a choice of voice, and offer auto-play. The Watch app has neither.

Minimum versions: iOS 17, tvOS 17, watchOS 10. Light and dark appearances are supported.

## Building

Open `Learning Things.xcodeproj` in Xcode.

| Scheme | Builds |
|---|---|
| Learning Things | iPhone, iPad and Apple TV. The iOS build also embeds the Watch app. |
| Learning Things Watch App | The Watch app on its own |

The project, targets and folders still use the earlier names "Learning Things" and "Learn Letters". The name users see is "Learn Things".

## Layout

- `Learn Letters/` - iPhone, iPad and Apple TV app
  - `ContentView.swift` - root view, TV letters and numbers screens, and the iPad interface
  - `Models/` - letter, number, shape and colour data
  - `Views/` - the other screens, and shared pieces in `Views/Components/`
  - `Services/LetterSpeaker.swift` - speech and voice choice
  - `Utilities/` - palette and layout helpers
  - `LetterWords.txt`, `LetterColors.txt` - letter content, also bundled in the Watch app
- `Learn Letters Watch/` - Apple Watch app
- `AppStore/` - listing text, web pages and screenshots
- `Posters/` - printable poster artwork for reference

## Releasing

The Watch app ships inside the iOS archive under one App Store listing, so its version and build number must match the iOS app's. Apple TV is archived separately. Check the Organizer shows today's archive and the expected build number before uploading.
