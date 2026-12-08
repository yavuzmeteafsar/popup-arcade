# Popup Arcade for iPhone

Native SwiftUI port of the Popup Arcade games. Work in progress.

## Requirements

- Xcode 26 or later (App Store uploads need the iOS 26 SDK)
- iOS 17 or later on the device
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) to create the Xcode project

## Build

```
brew install xcodegen
node tools/build-ios-assets.mjs
cd ios
xcodegen
open PopupArcade.xcodeproj
```

Pick your team under Signing & Capabilities, then run on a device or simulator.

Run the engine tests without Xcode:

```
swift test --package-path ios/ArcadeKit
```

## Structure

```
ios/project.yml                 XcodeGen project (bundle id, Info.plist, iPhone only, portrait)
ios/ArcadeKit/                  Swift package with no UI code
  Core/PixelGrid.swift          pixel grids and the pixel font
  Core/PixelCanvas.swift        draw list that every game renders into
  Core/ArcadeGame.swift         game protocol, input events, haptic events, score API, seeded RNG
  Games/*.swift                 one file per game, ported from games/*.js
  Generated/Pixels.swift        generated from core/pixels.js, do not edit by hand
ios/PopupArcade/                SwiftUI app
  App/                          entry point, game catalog, high score store, score API bridge
  Support/                      display link game loop, haptics, palette
  Views/                        menu, game screen, canvas renderer, about sheet
```

## Pixel art

`core/pixels.js` stays the single source for the font, icons and wordmark. After changing it, run `node tools/build-ios-assets.mjs` to regenerate `Pixels.swift` and the app icon.

## Adding a game

1. Add `ios/ArcadeKit/Sources/ArcadeKit/Games/<Name>.swift` with a `final class` that conforms to `ArcadeGame` and a `static let info: GameInfo`.
2. Draw into the `PixelCanvas` in logical pixels, send touches through `handle(_:now:)`, report scores through the `ScoreSink` it receives.
3. Add it to `Catalog.games` in `ios/PopupArcade/App/Catalog.swift`.
