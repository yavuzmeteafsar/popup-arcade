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
  <img alt="Chrome extension 1.2.0" src="https://img.shields.io/badge/chrome-1.2.0-111111">
  <img alt="iOS app 1.2.0" src="https://img.shields.io/badge/iOS-1.2.0-111111">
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
Snake. It already has a coming-soon card in the Chrome extension menu.

## Chrome extension

Click the joystick icon in the toolbar and pick a game in the popup. Theme and language follow your system, or you can choose them in the settings.

<p align="center">
  <img src="docs/screenshots/menu-light.png" alt="Popup Arcade menu in light mode" width="49%">
  <img src="docs/screenshots/menu-dark.png" alt="Popup Arcade menu in dark mode" width="49%">
</p>

## iPhone and iPad

The same six games, rebuilt natively in SwiftUI with touch controls, sound effects and haptic feedback. Theme, language, sound and haptics are in the settings, and a speaker button on the menu turns the sound on or off. On iPad the app supports resizable windows.

<p align="center">
  <img src="docs/screenshots/ios/iphone-menu.png" alt="Popup Arcade menu on iPhone" width="30%">
  <img src="docs/screenshots/ios/iphone-noughtline.png" alt="Noughtline on iPhone" width="30%">
  <img src="docs/screenshots/ios/iphone-laneweave.png" alt="Laneweave on iPhone" width="30%">
</p>

<p align="center">
  <img src="docs/screenshots/ios/ipad-polyfall.png" alt="Polyfall on iPad" width="60%">
</p>

## Controls

| Game | Chrome | iPhone and iPad | Score |
| --- | --- | --- | --- |
| Hopproo | Space / ↑ hop, ↓ crouch (fast fall in the air) | Tap right to hop, tap or hold left to duck | Distance |
| Polyfall | ← → move, ↑ / X rotate, Z rotate back, ↓ soft drop, Space hard drop, C hold, P pause | Tap to rotate, drag to move, drag down to drop faster, flick down to drop, flick up to hold | Points |
| Flagfield | Click reveal, right-click / Shift+click flag, click a number to chord, R restart | Tap to reveal, touch and hold to flag, tap a number to clear around it | Best time per difficulty |
| Noughtline | Click or 1–9 place, arrows + Space, R restart streak | Tap a square to place | Streak points per difficulty |
| Laneweave | ↑ / ↓ or W / S change lane, click above or below the car | Tap left or right to change lane, or swipe | Distance |
| Pingpix | Mouse or ↑ / ↓ / W / S move, Space start | Drag to move your paddle | Points |

## Features

- Black and white pixel-art style, in light and dark mode
- English and Turkish, with a "How to play" card and picture hints for the controls in every game
- Theme and language settings
- Sound effects on iPhone and iPad, which follow the silent switch and play along with your own music
- Free, with no ads, no accounts and no in-app purchases
- High scores stay on your device and are never sent anywhere
- No network requests and no tracking, so everything works offline ([privacy policy](PRIVACY.md))
- The Chrome extension asks only for the `storage` permission; the iPhone and iPad app asks for none
- Haptic feedback on iPhone, which you can turn off in the app
- Respects reduced-motion settings

## Install

### Chrome Web Store
Install Popup Arcade from the [Chrome Web Store](https://chromewebstore.google.com/detail/eoaibbkajcpedainbccbnfngjofhlapk), then pin it from the extensions menu and click the joystick icon.

### iPhone and iPad
Download Popup Arcade from the [App Store](https://apps.apple.com/app/popup-arcade/id6846833146). It is free, with no ads and no in-app purchases.

## How it's built

The Chrome extension is plain JavaScript with no dependencies, and every game is drawn on a canvas. The iPhone and iPad app is a native SwiftUI rebuild of the same six games.

All pixel art, from the logo and icons to the pixel font, is stored as `#` / `.` grids in a single file, `core/pixels.js`. The extension draws these grids directly, and the iOS app uses Swift code generated from the same file, so both versions always look the same.

## Changelog

See [CHANGELOG.md](CHANGELOG.md).

## License

Popup Arcade is **source available, not open source**. The code is public so that you can read it, and nothing more.

You can:

- read the code on GitHub
- download or clone a copy, only to read it
- fork the repository on GitHub, as GitHub's Terms of Service allow

You can't, without written permission:

- run, install or build the code from source, including loading the extension unpacked in Chrome or building the iOS app in Xcode
- change the code, or copy any part of it into another project
- publish, share, sell or upload the code or any build of it to an app store, extension store or download site

To play Popup Arcade, install it from the [Chrome Web Store](https://chromewebstore.google.com/detail/eoaibbkajcpedainbccbnfngjofhlapk) or the [App Store](https://apps.apple.com/app/popup-arcade/id6846833146). To ask for permission, [open an issue](https://github.com/yavuzmeteafsar/popup-arcade/issues).

Exceptions:

- Noughtline's game logic is adapted from Irmak Önder's [tic-tac-toe-minimax](https://github.com/irmakonder/tic-tac-toe-minimax). Those parts, in `games/noughtline.js` and `ios/ArcadeKit/Sources/ArcadeKit/Games/Noughtline.swift`, remain under the MIT License, with its copyright notice kept in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
- Versions published before December 12, 2026 were released under the GNU General Public License v3.0, and copies obtained under that license remain under it.

The Popup Arcade name, logo, icons and game names are reserved. See [TRADEMARKS.md](TRADEMARKS.md). The full terms are in [LICENSE](LICENSE).
