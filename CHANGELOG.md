# Changelog

## iOS 1.0.0 — 2026-12-16

First release of the iPhone and iPad app on the App Store.

- The six games rebuilt natively in SwiftUI: Hopproo, Polyfall, Flagfield, Noughtline, Laneweave and Pingpix.
- Touch controls for every game, and haptic feedback that can be turned off.
- iPhone in portrait; iPad in every orientation, with resizable windows.
- The same pixel art as the extension, generated from `core/pixels.js`.
- No network requests and no permissions. High scores are saved on the device.

## Chrome 1.1.0 — 2026-12-12

Three new games, six in total.

### Games
- **Noughtline**: noughts and crosses against a minimax CPU on Easy, Normal or Hard, or two players on one screen. Win streaks score +1 / +3 / +5 per win and +0 / +1 / +3 per draw, and the streak ends when the CPU wins. The best streak score is tracked per difficulty. The CPU logic is adapted from Irmak Önder's MIT-licensed tic-tac-toe-minimax ([notices](THIRD_PARTY_NOTICES.md)).
- **Laneweave**: weave a car through four lanes of traffic and trucks. Speed builds up over time and every wave leaves at least one lane open.
- **Pingpix**: paddle duel against a CPU that speeds up as you score. +1 for each return, +5 for each point won, three lives.

### Arcade
- New menu icons for the three games, `+` added to the pixel font.
- Coming soon: Snake.

## Chrome 1.0.0 — 2026-11-19

First release.

### Games
- **Hopproo**: endless runner with a pixel kangaroo. Hop over rocks and bushes, crouch under birds, fast-fall in the air, speed increases over time.
- **Polyfall**: falling-piece puzzle built only from 3-cell and 5-cell pieces (14 shapes) on a 14×14 square field. Ghost piece, hold, next preview, lock delay, levels and line-clear animation. Each piece type has its own pixel pattern.
- **Flagfield**: Easy (9×9, 10 mines) and Hard (16×16, 40 mines), safe first click, flags, chording. Best time is tracked per difficulty.

### Arcade
- Black and white pixel-art identity: arcade cabinet logo and wordmark, joystick toolbar icon (16/32/48 px), per-game icons and menu decorations, all generated from a single source (`core/pixels.js`).
- Game menu with best scores, shared score bar and high scores saved in `chrome.storage.local`.
- Light and dark mode, reduced-motion support.
- Coming soon: Pingpix, Snake, Highway.
