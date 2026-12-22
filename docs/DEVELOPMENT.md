# Maintainer notes

These notes are for the author of Popup Arcade. The [license](../LICENSE) does not allow anyone else to run, build or change this code.

## Chrome extension

### Structure

```
manifest.json
popup.html / popup.css / popup.js   menu, score bar, game lifecycle
core/registry.js                    games shown in the menu (+ coming soon cards)
core/storage.js                     high scores, settings and seen guides in chrome.storage.local
core/i18n.js                        English and Turkish texts
core/clock.js                       shared game clock that pauses every game
core/settings.js                    theme and language, settings card
core/guide.js / core/keys.js        How to play card, key hints and key drawings
core/dom.js                         small DOM helpers and pixel buttons
core/canvas-ui.js                   shared canvas palette, frames and message boxes
core/pixels.js                      pixel font, logos, icons and decorations (single source)
games/*.js                          one module per game
tools/build-icons.mjs               generates icons/ and assets/ from core/pixels.js
tools/build-ios-assets.mjs          generates Pixels.swift and the iOS app icon from core/pixels.js
assets/                             wordmark PNGs (stacked / row, black / white)
docs/                               README images, privacy page, these notes
```

### Pixel art

All pixel art lives in `core/pixels.js` as `#` / `.` grids. The popup renders them as SVG and the games draw them on canvas. After changing a grid, regenerate the PNG icons and wordmarks:

```
node tools/build-icons.mjs
```

Then regenerate `ios/ArcadeKit/Sources/ArcadeKit/Generated/Pixels.swift` and the iOS app icon:

```
node tools/build-ios-assets.mjs
```

### Adding a game

Create `games/<name>.js` exporting:

```js
export default {
  id: 'snake',
  name: 'Snake',
  icon: 'snake',
  width: 600,
  height: 400,
  scoreOrder: 'desc',
  guide: {
    goal: ['Eat and grow.', 'Ye ve büyü.'],
    hints: [{ keys: ['arrows'], label: ['Move', 'Yön'], detail: ['Arrow keys to move', 'Yön vermek için ok tuşları'] }],
  },
  isRunning: () => false,
  start({ canvas, ctx, width, height }, api) {},
  stop() {},
};
```

Add a 16×16 grid with the same key to `ICONS` in `core/pixels.js`, then add the game to `games` in `core/registry.js` (and remove it from `upcoming`).

`api` provides `setScore(value)`, `submit(value)` (returns `true` on a new high score), `getHigh()`, `setMode(mode)` for per-mode records and `flush()` to save immediately. Set `scoreOrder: 'asc'` when lower is better, `format(value)` for custom display and `modes: [{ id, label }]` to show per-mode bests on the menu card. Texts are `[English, Turkish]` pairs. Use `now()` and `nextFrame()` from `core/clock.js` instead of the browser timers, so the game stops while a card is open.


## iPhone and iPad app

### Requirements

- Xcode 26 or later (App Store uploads need the iOS 26 SDK)
- iOS 17 or later on the device

### Build

```
open ios/PopupArcade.xcodeproj
```

Pick your team under Signing & Capabilities, then run on a device or simulator.

Run the engine tests without Xcode:

```
swift test --package-path ios/ArcadeKit
```

### Structure

```
ios/PopupArcade.xcodeproj       Xcode project (bundle id, iPhone in portrait, iPad in every orientation); app sources are a synchronized folder
ios/Config/Info.plist           Info.plist keys Xcode cannot generate
ios/ArcadeKit/                  Swift package with no UI code
  Core/PixelGrid.swift          pixel grids and the pixel font
  Core/PixelCanvas.swift        draw list that every game renders into
  Core/ArcadeGame.swift         game protocol, input events, haptic and sound events, score API, seeded RNG
  Core/GameGuide.swift          How to play content
  Core/GameText.swift           in-game texts in English and Turkish
  Core/Sound.swift              sound names and levels
  Games/*.swift                 one file per game, ported from games/*.js
  Generated/Pixels.swift        generated from core/pixels.js, do not edit by hand
ios/PopupArcade/                SwiftUI app
  App/                          entry point, settings, game catalog, high score store, score API bridge
  Sounds/                       sound effects (WAV)
  Support/                      display link game loop, touch input, sound player, haptics, palette, app texts
  Views/                        menu, game screen, canvas renderer, guide card, settings
```

## Pixel art

`core/pixels.js` stays the single source for the font, icons and wordmark. After changing it, run `node tools/build-ios-assets.mjs` to regenerate `Pixels.swift` and the app icon.

## Adding a game

1. Add `ios/ArcadeKit/Sources/ArcadeKit/Games/<Name>.swift` with a `final class` that conforms to `ArcadeGame` and a `static let info: GameInfo`.
2. Draw into the `PixelCanvas` in logical pixels, send touches through `handle(_:now:)`, report scores through the `ScoreSink` it receives.
3. Add it to `Catalog.games` in `ios/PopupArcade/App/Catalog.swift`.
