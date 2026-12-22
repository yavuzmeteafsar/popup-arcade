import Foundation

public final class Flagfield: ArcadeGame {
    public var language: Language = .en
    private var words: GameText { GameText(language) }

    public static let info = GameInfo(
        id: "flagfield",
        name: "Flagfield",
        icon: "flagfield",
        order: .lowerIsBetter,
        modes: [GameMode(id: "easy", label: ModeNames.easy), GameMode(id: "hard", label: ModeNames.hard)],
        guide: GameGuide(
            goal: Phrase("Open every cell without a mine. Numbers count the mines around them.", "Mayınsız tüm hücreleri aç. Sayılar çevredeki mayınları gösterir."),
            hints: [
                GameHint("tap", label: Phrase("Open", "Aç"), detail: Phrase("Tap a cell to open it", "Açmak için hücreye dokun")),
                GameHint("tapHold", label: Phrase("Flag", "Bayrak"), detail: Phrase("Touch and hold to place a flag", "Bayrak koymak için basılı tut")),
                GameHint("tapNumber", label: Phrase("Around", "Çevre"), detail: Phrase("Tap a number to open the cells around it once its flags are placed", "Bayrakları tamamsa çevresini açmak için sayıya dokun"), cardOnly: true),
            ]
        ),
        format: { tenths in String(format: "%.1fs", Double(tenths) / 10) }
    )

    public let width: Double = 300
    public let height: Double = 364

    public var buttons: [GameButton] {
        [GameButton(id: "flag", label: words.flagModeButton, isOn: flagMode)]
    }

    enum Phase {
        case ready
        case playing
        case won
        case lost
    }

    struct Mode {
        let id: String
        let label: Phrase
        let cols: Int
        let rows: Int
        let mines: Int
        let cell: Double
        let digit: Double
        let sprite: Double
    }

    struct Tab {
        let mode: String
        let x: Double
        let y: Double
        let w: Double
        let h: Double
    }

    static let modes: [String: Mode] = [
        "easy": Mode(id: "easy", label: ModeNames.easy, cols: 9, rows: 9, mines: 10, cell: 32, digit: 3, sprite: 2),
        "hard": Mode(id: "hard", label: ModeNames.hard, cols: 16, rows: 16, mines: 40, cell: 18, digit: 2, sprite: 1),
    ]

    static func tabs(_ language: Language) -> [Tab] {
        let split: Double = language == .tr ? 72 : 64
        return [
            Tab(mode: "easy", x: 6, y: 8, w: split, h: 26),
            Tab(mode: "hard", x: 12 + split, y: 8, w: 128 - split, h: 26),
        ]
    }

    static let boardSize: Double = 288
    static let boardX: Double = 6
    static let boardY: Double = 66
    static let restartDelay: Double = 0.35
    static let maxTenths = 9999
    static let longPress: Double = 0.35
    static let driftLimit: Double = 14

    static var lastMode = "easy"

    static let flagIcon = Pixels.icons["flag"] ?? PixelGrid(["#"])
    static let mineIcon = Pixels.icons["mineSmall"] ?? PixelGrid(["#"])

    private let scores: ScoreSink
    private let feedback = FeedbackQueue()
    private var rng: GameRandom

    private(set) var phase: Phase = .ready
    private(set) var mode = "easy"
    private var cfg: Mode
    private(set) var mine: [Bool] = []
    private(set) var adj: [Int] = []
    private(set) var revealed: [Bool] = []
    private(set) var flagged: [Bool] = []
    private(set) var revealedCount = 0
    private var flags = 0
    private var startAt: Double = 0
    private var pausedAt: Double?
    private(set) var tenths = 0
    private var endAt: Double = 0
    private var exploded = -1
    private var record = false
    private var pressed: Int?
    private var pressedAt: Double = 0
    private var pressedPoint = PixelPoint(0, 0)
    private var longFired = false
    private var touchConsumed = false
    private(set) var flagMode = false

    public init(scores: ScoreSink, rng: GameRandom = GameRandom()) {
        self.scores = scores
        self.rng = rng
        self.cfg = Self.modes["easy"]!
        newGame(Self.lastMode)
    }

    private func index(_ c: Int, _ r: Int) -> Int {
        r * cfg.cols + c
    }

    func neighbors(_ i: Int) -> [Int] {
        let c = i % cfg.cols
        let r = i / cfg.cols
        var out: [Int] = []
        for dr in -1...1 {
            for dc in -1...1 where !(dr == 0 && dc == 0) {
                let nc = c + dc
                let nr = r + dr
                if nc >= 0 && nc < cfg.cols && nr >= 0 && nr < cfg.rows {
                    out.append(index(nc, nr))
                }
            }
        }
        return out
    }

    func newGame(_ nextMode: String? = nil) {
        mode = nextMode ?? mode
        Self.lastMode = mode
        cfg = Self.modes[mode] ?? Self.modes["easy"]!
        let total = cfg.cols * cfg.rows
        mine = Array(repeating: false, count: total)
        adj = Array(repeating: 0, count: total)
        revealed = Array(repeating: false, count: total)
        flagged = Array(repeating: false, count: total)
        revealedCount = 0
        flags = 0
        tenths = 0
        startAt = 0
        pausedAt = nil
        endAt = 0
        exploded = -1
        record = false
        pressed = nil
        longFired = false
        phase = .ready
        scores.setMode(mode)
        scores.setScore(0)
    }

    private func placeMines(safe: Int) {
        let excluded = Set([safe] + neighbors(safe))
        var candidates = (0..<mine.count).filter { !excluded.contains($0) }
        for k in 0..<cfg.mines {
            let j = k + rng.int(candidates.count - k)
            candidates.swapAt(k, j)
            mine[candidates[k]] = true
        }
        for i in 0..<mine.count {
            adj[i] = neighbors(i).filter { mine[$0] }.count
        }
    }

    private func flood(_ start: Int) {
        var queue = [start]
        while let i = queue.popLast() {
            if revealed[i] || flagged[i] { continue }
            revealed[i] = true
            revealedCount += 1
            if adj[i] == 0 {
                for n in neighbors(i) where !revealed[n] && !mine[n] {
                    queue.append(n)
                }
            }
        }
    }

    private func reveal(_ i: Int, now: Double) {
        if revealed[i] || flagged[i] { return }
        if mine[i] {
            lose(i, now: now)
            return
        }
        flood(i)
    }

    private func chord(_ i: Int, now: Double) {
        let around = neighbors(i)
        guard around.filter({ flagged[$0] }).count == adj[i] else { return }
        for n in around {
            if phase != .playing { return }
            reveal(n, now: now)
        }
    }

    func open(_ i: Int, now: Double) {
        if phase == .ready {
            if flagged[i] { return }
            placeMines(safe: i)
            phase = .playing
            startAt = now
        }
        guard phase == .playing else { return }
        let before = revealedCount
        if revealed[i] {
            chord(i, now: now)
        } else {
            reveal(i, now: now)
        }
        if phase == .playing {
            feedback.send(.tap)
            if revealedCount == mine.count - cfg.mines {
                win(now: now)
            } else if revealedCount > before {
                feedback.play(revealedCount == before + 1 ? .tap : .reveal)
            }
        }
    }

    func toggleFlag(_ i: Int) {
        guard phase == .ready || phase == .playing, !revealed[i] else { return }
        flagged[i].toggle()
        flags += flagged[i] ? 1 : -1
        feedback.send(.bump)
        feedback.play(.flag)
    }

    private func resumeClock(_ now: Double) {
        guard let paused = pausedAt else { return }
        startAt += max(0, now - paused)
        pausedAt = nil
    }

    private func elapsedTenths(_ now: Double) -> Int {
        min(Self.maxTenths, Int((now - startAt) * 10))
    }

    private func win(now: Double) {
        phase = .won
        endAt = now
        tenths = elapsedTenths(now)
        for i in 0..<mine.count where mine[i] {
            flagged[i] = true
        }
        flags = cfg.mines
        scores.setScore(tenths)
        record = scores.submit(tenths)
        scores.flush()
        feedback.send(.success)
        feedback.play(.win)
        if record { feedback.play(.sparkle, after: 0.4) }
    }

    private func lose(_ i: Int, now: Double) {
        phase = .lost
        endAt = now
        exploded = i
        feedback.send(.failure)
        feedback.play(.crash)
    }

    private func drifted(to point: PixelPoint) -> Bool {
        let d = point - pressedPoint
        return max(abs(d.x), abs(d.y)) > max(Self.driftLimit, cfg.cell * 0.5)
    }

    private func cellAt(_ p: PixelPoint) -> Int? {
        let c = Int(((p.x - Self.boardX) / cfg.cell).rounded(.down))
        let r = Int(((p.y - Self.boardY) / cfg.cell).rounded(.down))
        guard c >= 0, r >= 0, c < cfg.cols, r < cfg.rows else { return nil }
        return index(c, r)
    }

    private func tabAt(_ p: PixelPoint) -> Tab? {
        Self.tabs(language).first { p.x >= $0.x && p.x < $0.x + $0.w && p.y >= $0.y && p.y < $0.y + $0.h }
    }

    private var ended: Bool {
        phase == .won || phase == .lost
    }

    private func canRestart(_ now: Double) -> Bool {
        ended && now - endAt >= Self.restartDelay
    }

    public func tick(dt: Double, now: Double) {
        resumeClock(now)
        if phase == .playing {
            let next = elapsedTenths(now)
            if next != tenths {
                tenths = next
                scores.setScore(tenths)
            }
        }
        if let i = pressed, !longFired, now - pressedAt >= Self.longPress {
            longFired = true
            if flagMode {
                open(i, now: now)
            } else {
                toggleFlag(i)
            }
        }
    }

    public func handle(_ event: InputEvent, now: Double) {
        resumeClock(now)
        switch event {
        case .down(let point):
            touchConsumed = false
            if let tab = tabAt(point) {
                newGame(tab.mode)
                feedback.send(.selection)
                feedback.play(.chip)
                touchConsumed = true
                return
            }
            if ended {
                if canRestart(now) { newGame() }
                touchConsumed = true
                return
            }
            guard let i = cellAt(point) else { return }
            pressed = i
            pressedAt = now
            pressedPoint = point
            longFired = false
        case .moved(let point):
            if pressed != nil && drifted(to: point) { pressed = nil }
        case .up(let point):
            defer { pressed = nil }
            guard !touchConsumed, let i = pressed, !longFired, !drifted(to: point) else { return }
            if flagMode {
                toggleFlag(i)
            } else {
                open(i, now: now)
            }
        case .cancelled:
            pressed = nil
        case .button(let id):
            if id == "flag" {
                flagMode.toggle()
                feedback.send(.selection)
                feedback.play(.chip)
            }
        }
    }

    public func suspend(now: Double) {
        pressed = nil
        if phase == .playing && pausedAt == nil { pausedAt = now }
        scores.flush()
    }

    public func drainFeedback() -> [Feedback] {
        feedback.drain()
    }

    public func drainSounds() -> [SoundCue] {
        feedback.drainSounds()
    }

    private func drawSprite(_ c: inout PixelCanvas, _ grid: PixelGrid, _ px: Double, _ py: Double, scale: Double) {
        let w = Double(grid.width) * scale
        let h = Double(grid.height) * scale
        c.drawGrid(grid, (px + (cfg.cell - w) / 2).rounded(), (py + (cfg.cell - h) / 2).rounded(), scale: scale)
    }

    private func drawCross(_ c: inout PixelCanvas, _ px: Double, _ py: Double) {
        let s = cfg.cell
        let step = max(1, (s / 9).rounded(.down))
        var k: Double = 2
        while k < s - 2 {
            c.fillRect(px + k, py + k, step, step)
            c.fillRect(px + s - k - step, py + k, step, step)
            k += step
        }
    }

    private func drawCell(_ c: inout PixelCanvas, _ i: Int) {
        let col = i % cfg.cols
        let row = i / cfg.cols
        let px = Self.boardX + Double(col) * cfg.cell
        let py = Self.boardY + Double(row) * cfg.cell
        let inner = cfg.cell - 2
        let showMine = phase == .lost && mine[i]
        let wrongFlag = phase == .lost && flagged[i] && !mine[i]

        if revealed[i] || showMine || wrongFlag {
            c.ink = .faint
            c.strokeRect(px, py, cfg.cell, cfg.cell, size: 1)
            if i == exploded {
                c.ink = .soft
                c.fillRect(px + 1, py + 1, inner, inner)
            }
            c.ink = .ink
            if showMine && !flagged[i] {
                drawSprite(&c, Self.mineIcon, px, py, scale: cfg.sprite)
            } else if showMine && flagged[i] {
                drawSprite(&c, Self.flagIcon, px, py, scale: cfg.sprite)
            } else if wrongFlag {
                drawSprite(&c, Self.flagIcon, px, py, scale: cfg.sprite)
                drawCross(&c, px, py)
            } else if adj[i] > 0 {
                let label = String(adj[i])
                let w = PixelFont.width(of: label, scale: cfg.digit)
                c.drawText(label, px + (cfg.cell - w) / 2, py + (cfg.cell - 7 * cfg.digit) / 2, scale: cfg.digit, align: .left)
            }
            return
        }

        let isPressed = pressed == i && !flagged[i] && !ended && !longFired
        if isPressed {
            c.ink = .faint
            c.strokeRect(px, py, cfg.cell, cfg.cell, size: 1)
            return
        }

        c.ink = .ink
        c.fillRect(px + 1, py + 1, inner, inner)
        if flagged[i] {
            c.ink = .bg
            drawSprite(&c, Self.flagIcon, px, py, scale: cfg.sprite)
        }
        c.ink = .ink
    }

    private func drawTabs(_ c: inout PixelCanvas) {
        for tab in Self.tabs(language) {
            let active = tab.mode == mode
            c.ink = .ink
            if active {
                c.fillRect(tab.x, tab.y, tab.w, tab.h)
            } else {
                c.strokeRect(tab.x, tab.y, tab.w, tab.h)
            }
            c.ink = active ? .bg : .ink
            c.drawText(language.pixelCase(Self.modes[tab.mode]?.label.text(language) ?? ""), tab.x + tab.w / 2, tab.y + 6, scale: 2)
        }
        c.ink = .ink
    }

    private func drawStatus(_ c: inout PixelCanvas, now: Double) {
        c.ink = .ink
        let right = width - 6
        let y: Double = 14
        if phase == .won {
            let blinkOn = Int(now * 1000 / 400) % 2 == 0
            let text = record ? (blinkOn ? words.newBest : "") : words.cleared
            if !text.isEmpty { c.drawText(text, right, y, scale: 2, align: .right) }
            return
        }
        if phase == .lost {
            c.drawText(words.tapToRetry, right, y, scale: 2, align: .right)
            return
        }
        let count = String(cfg.mines - flags)
        let w = c.drawText(count, right, y, scale: 2, align: .right)
        c.drawGrid(Self.mineIcon, right - w - 26, y - 2, scale: 2)
    }

    public func render(into c: inout PixelCanvas, now: Double) {
        c.clear()
        drawTabs(&c)
        drawStatus(&c, now: now)
        c.ink = .ink
        c.strokeRect(Self.boardX - 4, Self.boardY - 4, Self.boardSize + 8, Self.boardSize + 8)
        for i in 0..<mine.count {
            drawCell(&c, i)
        }
    }
}
