<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo-dark.png">
    <img src="docs/logo-light.png" alt="Popup Arcade" width="420">
  </picture>
</p>

<p align="center">
  Tiny pixel-art arcade games for your Chrome toolbar, iPhone and iPad.<br>
  Pick a game, beat your best.
</p>

<p align="center">
  <img alt="Version" src="https://img.shields.io/badge/version-1.1.0-111111">
  <img alt="Manifest V3" src="https://img.shields.io/badge/manifest-v3-111111">
  <img alt="License" src="https://img.shields.io/badge/license-source--available-111111">
</p>

<p align="center">
  <a href="https://chromewebstore.google.com/detail/eoaibbkajcpedainbccbnfngjofhlapk"><img alt="Available in the Chrome Web Store" src="https://img.shields.io/badge/Chrome_Web_Store-Install-111111?logo=googlechrome&logoColor=white&style=for-the-badge"></a>
  <a href="https://apps.apple.com/app/popup-arcade/id6846833146"><img alt="Download on the App Store" src="https://img.shields.io/badge/App_Store-Download-111111?logo=apple&logoColor=white&style=for-the-badge"></a>
</p>

<p align="center">
  <img src="docs/cover.png" alt="Popup Arcade on Chrome, iPhone and iPad" width="100%">
</p>

## Games

### Hopproo
An endless runner starring a pixel kangaroo. Hop over rocks and bushes, crouch under birds and see how far you can go as the outback speeds up.

<img src="docs/screenshots/hopproo.png" alt="Hopproo" width="640">

### Polyfall
A falling-piece puzzle built only from 3-cell and 5-cell pieces on a 14×14 square field. Every piece type has its own pixel pattern, with ghost piece, hold and next preview.

<img src="docs/screenshots/polyfall.png" alt="Polyfall" width="640">

### Flagfield
Reveal the field without hitting a mine. Easy (9×9) and Hard (16×16) modes, safe first click, flags and chording, with a best time for each difficulty.

<img src="docs/screenshots/flagfield.png" alt="Flagfield" width="640">

### Noughtline
Noughts and crosses against a minimax CPU on Easy, Normal or Hard, or with a friend on the same screen. Build a win streak and keep it alive, since one CPU win ends it.

<img src="docs/screenshots/noughtline.png" alt="Noughtline" width="640">

### Laneweave
Weave through four lanes of traffic as the road speeds up. Every wave leaves a gap, find it in time.

<img src="docs/screenshots/laneweave.png" alt="Laneweave" width="640">

### Pingpix
A paddle duel against a CPU that gets faster every time you score. Return the ball for points and win rallies for more, with three lives.

<img src="docs/screenshots/pingpix.png" alt="Pingpix" width="640">

### Coming soon
Snake.

## Chrome extension

Click the joystick icon in the toolbar and pick a game in the popup. Light and dark mode follow your system setting.

<p align="center">
  <img src="docs/screenshots/menu-light.png" alt="Popup Arcade menu in light mode" width="49%">
  <img src="docs/screenshots/menu-dark.png" alt="Popup Arcade menu in dark mode" width="49%">
</p>

## iPhone and iPad

The same six games, rebuilt natively in SwiftUI with touch controls and haptic feedback. On iPad the app supports resizable windows.

<p align="center">
  <img src="docs/screenshots/ios/iphone-menu.png" alt="Popup Arcade menu on iPhone" width="30%">
  <img src="docs/screenshots/ios/iphone-noughtline.png" alt="Noughtline on iPhone" width="30%">
  <img src="docs/screenshots/ios/iphone-laneweave.png" alt="Laneweave on iPhone" width="30%">
</p>

<p align="center">
  <img src="docs/screenshots/ios/ipad-polyfall.png" alt="Polyfall on iPad" width="60%">
</p>

## Controls

| Game | Controls | Score |
| --- | --- | --- |
| Hopproo | Space / ↑ hop, ↓ crouch (fast fall in the air) | Distance |
| Polyfall | ← → move, ↑ / X rotate, Z rotate back, ↓ soft drop, Space hard drop, C hold, P pause | Points |
| Flagfield | Click reveal, right-click / Shift+click flag, click a number to chord, R restart | Best time per difficulty |
| Noughtline | Click or 1–9 place, arrows + Space, R restart streak | Streak points per difficulty |
| Laneweave | ↑ / ↓ or W / S change lane, click above or below the car | Distance |
| Pingpix | Mouse or ↑ / ↓ / W / S move, Space start | Points |

## Features

- Black and white pixel-art style, in light and dark mode
- High scores saved locally with `chrome.storage.local`, nothing leaves your browser
- Only the `storage` permission, no network access, no tracking ([privacy policy](PRIVACY.md))
- Works offline
- Respects reduced-motion settings

## Install

### Chrome Web Store
Install Popup Arcade from the [Chrome Web Store](https://chromewebstore.google.com/detail/eoaibbkajcpedainbccbnfngjofhlapk), then pin it from the extensions menu and click the joystick icon.

### iPhone and iPad
Download Popup Arcade from the [App Store](https://apps.apple.com/app/popup-arcade/id6846833146). It is free, with no ads and no in-app purchases.

### From source
1. Download or clone this repository
2. Open `chrome://extensions`
3. Enable **Developer mode**
4. Click **Load unpacked** and select the project folder

## Project structure

```
manifest.json
popup.html / popup.css / popup.js   menu, score bar, game lifecycle
core/registry.js                    games shown in the menu (+ coming soon cards)
core/storage.js                     high scores in chrome.storage.local
core/canvas-ui.js                   shared canvas palette, frames and message boxes
core/pixels.js                      pixel font, logos, icons and decorations (single source)
games/*.js                          one module per game
tools/build-icons.mjs               generates icons/ and assets/ from core/pixels.js
assets/                             wordmark PNGs (stacked / row, black / white)
docs/                               README images
```

## Pixel art

All pixel art lives in `core/pixels.js` as `#` / `.` grids. The popup renders them as SVG and the games draw them on canvas. After changing a grid, regenerate the PNG icons and wordmarks:

```
node tools/build-icons.mjs
```

## Adding a game

Create `games/<name>.js` exporting:

```js
export default {
  id: 'snake',
  name: 'Snake',
  icon: 'snake',
  width: 600,
  height: 400,
  scoreOrder: 'desc',
  controls: 'Arrow keys move',
  start({ canvas, ctx, width, height }, api) {},
  stop() {},
};
```

Add a 16×16 grid with the same key to `ICONS` in `core/pixels.js`, then add the game to `games` in `core/registry.js` (and remove it from `upcoming`).

`api` provides `setScore(value)`, `submit(value)` (returns `true` on a new high score), `getHigh()`, `setMode(mode)` for per-mode records and `flush()` to save immediately. Set `scoreOrder: 'asc'` when lower is better, `format(value)` for custom display and `modes: [{ id, label }]` to show per-mode bests on the menu card.

## Changelog

See [CHANGELOG.md](CHANGELOG.md).

## License

Popup Arcade is source available, not open source. You can read the code and learn from it, but all rights are reserved: copying it into other work, redistributing it or publishing builds needs written permission. See [LICENSE](LICENSE).

Noughtline's game logic is adapted from Irmak Önder's [tic-tac-toe-minimax](https://github.com/irmakonder/tic-tac-toe-minimax). Those parts, in `games/noughtline.js` and `ios/ArcadeKit/Sources/ArcadeKit/Games/Noughtline.swift`, remain under the MIT License, with its copyright notice kept in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Versions published before December 12, 2026 were released under the GNU General Public License v3.0, and copies obtained under that license remain under it.

The Popup Arcade name, logo, icons and game names are reserved. See [TRADEMARKS.md](TRADEMARKS.md).
