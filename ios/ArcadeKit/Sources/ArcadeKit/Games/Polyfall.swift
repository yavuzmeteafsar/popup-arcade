import Foundation

public final class Polyfall: ArcadeGame {
    public var language: Language = .en
    private var words: GameText { GameText(language) }
    public var needsFullFrameRate: Bool { phase == .running }

    public static let info = GameInfo(
        id: "polyfall",
        name: "Polyfall",
        icon: "polyfall",
        guide: GameGuide(
            goal: Phrase("Fill whole rows to clear them.", "Satırları boşluksuz doldur, silinsinler."),
            hints: [
                GameHint("tap", label: Phrase("Rotate", "Döndür"), detail: Phrase("Tap to rotate. The side you tap sets the direction", "Döndürmek için dokun. Yönü dokunduğun taraf belirler")),
                GameHint("dragSide", label: Phrase("Move", "Kaydır"), detail: Phrase("Drag sideways to move", "Taşımak için sağa sola kaydır")),
                GameHint("dragDown", label: Phrase("Faster", "Hızlan"), detail: Phrase("Drag down and hold to fall faster", "Hızlandırmak için aşağı çekip tut")),
                GameHint("flickDown", label: Phrase("Drop", "Düşür"), detail: Phrase("Flick down quickly to drop at once", "Direkt düşürmek için hızlıca aşağı fiske at")),
                GameHint("flickUp", label: Phrase("Hold", "Sakla"), detail: Phrase("Swipe up to keep the piece for later", "Parçayı sonraya saklamak için yukarı kaydır")),
            ]
        )
    )

    public private(set) var width: Double = 300
    public private(set) var height: Double = 400
    private(set) var wide = false
    private var boardX: Double = 10
    private var boardY: Double = 108

    public var buttons: [GameButton] {
        [
            GameButton(id: "hold", label: words.holdButton),
            GameButton(id: "pause", label: phase == .paused ? words.resumeButton : words.pauseButton, isOn: phase == .paused),
        ]
    }

    enum Phase {
        case ready
        case running
        case paused
        case over
    }

    struct Piece {
        var type: Int
        var rot: Int
        var x: Int
        var y: Int
    }

    struct Clearing {
        var rows: [Int]
        var t: Double
    }

    enum Axis {
        case none
        case horizontal
        case vertical
    }

    struct Touch {
        var start: PixelPoint
        var startTime: Double
        var last: PixelPoint
        var lastTime: Double
        var axis: Axis = .none
        var movedCells = 0
        var velocityY: Double = 0
        var usedHold = false
        var consumed = false
    }

    static let cols = 14
    static let rows = 14
    static let hidden = 3
    static let cell: Double = 20
    static let leftCX: Double = 50
    static let rightCX: Double = 250
    static let previewCell: Double = 12
    static let lockDelay: Double = 0.5
    static let maxLockResets = 15
    static let clearTime: Double = 0.3
    static let softDropInterval: Double = 0.07
    static let restartDelay: Double = 0.35
    static let lineScores = [0, 100, 300, 500, 800, 1200]
    static let slop: Double = 8
    static let tapTime: Double = 0.3
    static let flickVelocity: Double = 700
    static let flickDistance: Double = 60
    static let flickTime: Double = 0.25
    static let flickRest: Double = 0.06
    static let holdSwipe: Double = 40

    static let shapes: [[String]] = [
        ["...", "###", "..."],
        ["#.", "##"],
        [".##", "##.", ".#."],
        [".....", ".....", "#####", ".....", "....."],
        ["....", "####", "#...", "...."],
        ["....", "##..", ".###", "...."],
        ["##.", "##.", "#.."],
        ["###", ".#.", ".#."],
        ["#.#", "###", "..."],
        ["#..", "#..", "###"],
        ["#..", "##.", ".##"],
        [".#.", "###", ".#."],
        ["....", "####", ".#..", "...."],
        ["##.", ".#.", ".##"],
    ]

    static let kicks: [(Int, Int)] = [(0, 0), (-1, 0), (1, 0), (0, -1), (-1, -1), (1, -1), (-2, 0), (2, 0), (0, -2)]

    static func rotateCW(_ m: [[Character]]) -> [[Character]] {
        let n = m.count
        return (0..<n).map { y in (0..<n).map { x in m[n - 1 - x][y] } }
    }

    static func cells(of m: [[Character]]) -> [(Int, Int)] {
        var out: [(Int, Int)] = []
        for (y, row) in m.enumerated() {
            for (x, ch) in row.enumerated() where ch == "#" {
                out.append((x, y))
            }
        }
        return out
    }

    static let rotations: [[[(Int, Int)]]] = shapes.map { shape -> [[(Int, Int)]] in
        var states: [[[Character]]] = [shape.map { Array($0) }]
        for i in 1..<4 {
            states.append(Polyfall.rotateCW(states[i - 1]))
        }
        return states.map { Polyfall.cells(of: $0) }
    }

    static func patternGrid(_ filled: (Int, Int) -> Bool) -> PixelGrid {
        PixelGrid(width: 9, height: 9, filled: filled)
    }

    static func edge(_ x: Int, _ y: Int, _ t: Int = 1) -> Bool {
        x < t || y < t || x > 8 - t || y > 8 - t
    }

    static func inBox(_ x: Int, _ y: Int, _ a: Int, _ b: Int) -> Bool {
        x >= a && x <= b && y >= a && y <= b
    }

    static let patternList: [PixelGrid] = [
        Polyfall.patternGrid { _, _ in true },
        Polyfall.patternGrid { x, y in Polyfall.edge(x, y) || (Polyfall.inBox(x, y, 2, 6) && !Polyfall.inBox(x, y, 3, 5)) || (x == 4 && y == 4) },
        Polyfall.patternGrid { x, y in Polyfall.edge(x, y) || Polyfall.inBox(x, y, 3, 5) },
        Polyfall.patternGrid { x, y in Polyfall.edge(x, y) || (x + y) % 3 == 0 },
        Polyfall.patternGrid { x, y in Polyfall.edge(x, y) || (x + y) % 2 == 0 },
        Polyfall.patternGrid { x, y in Polyfall.edge(x, y) || y % 2 == 0 },
        Polyfall.patternGrid { x, y in Polyfall.edge(x, y, 2) },
        Polyfall.patternGrid { x, y in Polyfall.edge(x, y) || x % 2 == 0 },
    ]

    static func pattern(for type: Int) -> PixelGrid {
        patternList[type % patternList.count]
    }

    static let ghost = Polyfall.patternGrid { x, y in Polyfall.edge(x, y) && (x + y) % 2 == 0 }

    static func gravityInterval(_ level: Int) -> Double {
        max(1.0 / 60.0, pow(0.8 - Double(level - 1) * 0.007, Double(level - 1)))
    }

    static func dropInterval(level: Int, softDrop: Bool) -> Double {
        let gravity = gravityInterval(level)
        return softDrop ? min(softDropInterval, gravity / 2) : gravity
    }

    private let scores: ScoreSink
    private let feedback = FeedbackQueue()
    private var rng: GameRandom

    private(set) var phase: Phase = .ready
    private var overAt: Double = 0
    private(set) var board: [[Int?]] = []
    private var bag: [Int] = []
    private(set) var current: Piece?
    private(set) var nextType = 0
    private(set) var holdType: Int?
    private var canHold = true
    private(set) var score = 0
    private(set) var lines = 0
    private(set) var level = 1
    private var dropTimer: Double = 0
    private var lockTimer: Double = 0
    private var lockResets = 0
    private var lowestY = 0
    private var clearing: Clearing?
    private var record = false
    private var softDrop = false
    private var touch: Touch?

    public init(scores: ScoreSink, rng: GameRandom = GameRandom()) {
        self.scores = scores
        self.rng = rng
        reset()
    }

    private static func emptyRow() -> [Int?] {
        Array(repeating: nil, count: cols)
    }

    private func takeNext() -> Int {
        if bag.isEmpty {
            bag = Array(0..<Self.shapes.count)
            bag.shuffle(using: &rng)
        }
        return bag.removeLast()
    }

    func cellsOf(_ type: Int, _ rot: Int, _ x: Int, _ y: Int) -> [(Int, Int)] {
        Self.rotations[type][rot].map { (x + $0.0, y + $0.1) }
    }

    func fits(_ type: Int, _ rot: Int, _ x: Int, _ y: Int) -> Bool {
        cellsOf(type, rot, x, y).allSatisfy { cx, cy in
            cx >= 0 && cx < Self.cols && cy >= 0 && cy < Self.rows + Self.hidden && board[cy][cx] == nil
        }
    }

    private func onGround() -> Bool {
        guard let p = current else { return false }
        return !fits(p.type, p.rot, p.x, p.y + 1)
    }

    private func addScore(_ points: Int) {
        guard points > 0 else { return }
        score += points
        scores.setScore(score)
        if scores.submit(score) { record = true }
    }

    private func spawn(_ type: Int, now: Double) {
        let cells = Self.rotations[type][0]
        let xs = cells.map { $0.0 }
        let ys = cells.map { $0.1 }
        let minX = xs.min() ?? 0
        let width = (xs.max() ?? 0) - minX + 1
        let piece = Piece(type: type, rot: 0, x: (Self.cols - width) / 2 - minX, y: Self.hidden - ((ys.max() ?? 0) + 1))
        current = piece
        dropTimer = 0
        lockTimer = 0
        lockResets = 0
        lowestY = piece.y
        if !fits(type, 0, piece.x, piece.y) { gameOver(now: now) }
    }

    private func spawnNext(now: Double) {
        spawn(nextType, now: now)
        nextType = takeNext()
        canHold = true
    }

    private func reset() {
        board = (0..<(Self.rows + Self.hidden)).map { _ in Self.emptyRow() }
        bag = []
        nextType = takeNext()
        holdType = nil
        score = 0
        lines = 0
        level = 1
        clearing = nil
        record = false
        softDrop = false
        scores.setScore(0)
        spawnNext(now: 0)
    }

    private func afterManipulation() {
        if onGround() && lockResets < Self.maxLockResets {
            lockTimer = 0
            lockResets += 1
        }
    }

    @discardableResult
    private func move(_ dx: Int) -> Bool {
        guard var p = current, fits(p.type, p.rot, p.x + dx, p.y) else { return false }
        p.x += dx
        current = p
        feedback.play(.move)
        afterManipulation()
        return true
    }

    private func rotate(_ dir: Int) {
        guard var p = current else { return }
        let to = (p.rot + dir + 4) % 4
        for (kx, ky) in Self.kicks where fits(p.type, to, p.x + kx, p.y + ky) {
            p.x += kx
            p.y += ky
            p.rot = to
            current = p
            afterManipulation()
            feedback.send(.selection)
            feedback.play(.move)
            return
        }
    }

    func dropDistance() -> Int {
        guard let p = current else { return 0 }
        var d = 0
        while fits(p.type, p.rot, p.x, p.y + d + 1) {
            d += 1
        }
        return d
    }

    private func hardDrop(now: Double) {
        guard var p = current else { return }
        let d = dropDistance()
        p.y += d
        current = p
        addScore(d * 2)
        feedback.send(.impact)
        lock(now: now)
    }

    private func hold(now: Double) {
        guard canHold, let p = current else { return }
        if let swap = holdType {
            holdType = p.type
            spawn(swap, now: now)
        } else {
            holdType = p.type
            spawnNext(now: now)
        }
        canHold = false
        feedback.send(.selection)
        feedback.play(.spawn)
    }

    private func releaseTouch() {
        touch?.consumed = true
        softDrop = false
    }

    private func isFlick(_ t: Touch, to point: PixelPoint, now: Double) -> Bool {
        t.axis == .vertical
            && point.y - t.start.y >= Self.flickDistance
            && now - t.startTime <= Self.flickTime
            && now - t.lastTime <= Self.flickRest
            && t.velocityY > Self.flickVelocity
    }

    private func lock(now: Double) {
        guard let p = current else { return }
        releaseTouch()
        feedback.play(.drop)
        let cells = cellsOf(p.type, p.rot, p.x, p.y)
        for (cx, cy) in cells {
            board[cy][cx] = p.type
        }
        if cells.allSatisfy({ $0.1 < Self.hidden }) {
            gameOver(now: now)
            return
        }
        var full: [Int] = []
        for (y, row) in board.enumerated() where row.allSatisfy({ $0 != nil }) {
            full.append(y)
        }
        current = nil
        if full.isEmpty {
            feedback.send(.bump)
            spawnNext(now: now)
        } else {
            clearing = Clearing(rows: full, t: 0)
            feedback.send(full.count >= 4 ? .success : .impact)
            feedback.play(.clear)
        }
    }

    private func finishClear(now: Double) {
        guard let rows = clearing?.rows else { return }
        board = board.enumerated().filter { !rows.contains($0.offset) }.map(\.element)
        while board.count < Self.rows + Self.hidden {
            board.insert(Self.emptyRow(), at: 0)
        }
        lines += rows.count
        addScore(Self.lineScores[min(rows.count, Self.lineScores.count - 1)] * level)
        level = lines / 10 + 1
        clearing = nil
        spawnNext(now: now)
    }

    private func gameOver(now: Double) {
        phase = .over
        overAt = now
        softDrop = false
        feedback.send(.failure)
        feedback.finish(record: record, after: 0.15)
        scores.flush()
    }

    private func start(now: Double) {
        if phase == .over && now - overAt < Self.restartDelay { return }
        reset()
        phase = .running
    }

    public func tick(dt: Double, now: Double) {
        guard phase == .running else { return }
        let dt = min(dt, 0.05)
        if var c = clearing {
            c.t += dt
            clearing = c
            if c.t >= Self.clearTime { finishClear(now: now) }
            return
        }
        guard current != nil else { return }

        let interval = Self.dropInterval(level: level, softDrop: softDrop)
        dropTimer = min(dropTimer, interval) + dt
        while dropTimer >= interval {
            dropTimer -= interval
            guard var p = current, fits(p.type, p.rot, p.x, p.y + 1) else {
                dropTimer = 0
                break
            }
            p.y += 1
            current = p
            if softDrop { addScore(1) }
            if p.y > lowestY {
                lowestY = p.y
                lockResets = 0
            }
        }

        if onGround() {
            lockTimer += dt
            if lockTimer >= Self.lockDelay { lock(now: now) }
        } else {
            lockTimer = 0
        }
    }

    public func handle(_ event: InputEvent, now: Double) {
        switch event {
        case .down(let point):
            var t = Touch(start: point, startTime: now, last: point, lastTime: now)
            switch phase {
            case .ready, .over:
                start(now: now)
                t.consumed = true
            case .paused:
                phase = .running
                t.consumed = true
            case .running:
                break
            }
            touch = t
        case .moved(let point):
            guard var t = touch, !t.consumed, phase == .running else { return }
            let elapsed = now - t.lastTime
            if elapsed > 0.001 {
                let instant = (point.y - t.last.y) / elapsed
                t.velocityY = t.velocityY * 0.4 + instant * 0.6
            }
            t.last = point
            t.lastTime = now
            let d = point - t.start
            if t.axis == .none && max(abs(d.x), abs(d.y)) > Self.slop {
                t.axis = abs(d.x) > abs(d.y) ? .horizontal : .vertical
            }
            switch t.axis {
            case .horizontal:
                let target = Int(d.x / Self.cell)
                while t.movedCells < target {
                    t.movedCells += 1
                    move(1)
                }
                while t.movedCells > target {
                    t.movedCells -= 1
                    move(-1)
                }
            case .vertical:
                softDrop = d.y > Self.slop
                if d.y < -Self.holdSwipe && !t.usedHold {
                    t.usedHold = true
                    t.consumed = true
                    hold(now: now)
                }
            case .none:
                break
            }
            touch = t
        case .up(let point):
            defer {
                touch = nil
                softDrop = false
            }
            guard let t = touch, !t.consumed, phase == .running else { return }
            if t.axis == .none && now - t.startTime < Self.tapTime {
                rotate(point.x >= width / 2 ? 1 : -1)
            } else if isFlick(t, to: point, now: now) {
                hardDrop(now: now)
            }
        case .cancelled:
            touch = nil
            softDrop = false
        case .button(let id):
            switch id {
            case "hold":
                if phase == .running { hold(now: now) }
            case "pause":
                feedback.play(.chip)
                if phase == .running {
                    phase = .paused
                    softDrop = false
                } else if phase == .paused {
                    phase = .running
                }
            default:
                break
            }
        }
    }

    public func suspend(now: Double) {
        softDrop = false
        touch = nil
        if phase == .running { phase = .paused }
        scores.flush()
    }

    public func drainFeedback() -> [Feedback] {
        feedback.drain()
    }

    public func drainSounds() -> [SoundCue] {
        feedback.drainSounds()
    }

    private func drawCell(_ c: inout PixelCanvas, _ px: Double, _ py: Double, _ pattern: PixelGrid, scale: Double = 2) {
        c.drawGrid(pattern, px + 1, py + 1, scale: scale)
    }

    private func drawPiece(_ c: inout PixelCanvas, _ p: Piece, y: Int, pattern: PixelGrid) {
        for (cx, cy) in cellsOf(p.type, p.rot, p.x, y) where cy >= Self.hidden {
            drawCell(&c, boardX + Double(cx) * Self.cell, boardY + Double(cy - Self.hidden) * Self.cell, pattern)
        }
    }

    private func drawPreview(_ c: inout PixelCanvas, type: Int, cx: Double, cy: Double) {
        let cells = Self.rotations[type][0]
        let xs = cells.map { $0.0 }
        let ys = cells.map { $0.1 }
        let minX = xs.min() ?? 0
        let minY = ys.min() ?? 0
        let size = Self.previewCell
        let w = Double((xs.max() ?? 0) - minX + 1) * size
        let h = Double((ys.max() ?? 0) - minY + 1) * size
        let ox = (cx - w / 2).rounded()
        let oy = (cy - h / 2).rounded()
        for (x, y) in cells {
            drawCell(&c, ox + Double(x - minX) * size, oy + Double(y - minY) * size, Self.pattern(for: type), scale: 1)
        }
    }

    private func drawPanel(_ c: inout PixelCanvas, cx: Double, label: String, type: Int?, dim: Bool) {
        c.ink = .ink
        c.drawText(label, cx, 4, scale: 2)
        c.strokeRect(cx - 42, 22, 84, 66)
        if let type {
            c.ink = dim ? .soft : .ink
            drawPreview(&c, type: type, cx: cx, cy: 55)
        }
        c.ink = .ink
    }

    private func drawStats(_ c: inout PixelCanvas) {
        let cx = width / 2
        c.ink = .ink
        c.drawText(words.level, cx, 4, scale: 2)
        c.drawText(String(level), cx, 20, scale: 3)
        c.drawText(words.lines, cx, 50, scale: 2)
        c.drawText(String(lines), cx, 66, scale: 3)
    }

    private func drawBoard(_ c: inout PixelCanvas) {
        c.ink = .faint
        for r in 0..<Self.rows {
            for col in 0..<Self.cols {
                c.fillRect(boardX + Double(col) * Self.cell + 9, boardY + Double(r) * Self.cell + 9, 2, 2)
            }
        }
        c.ink = .ink
        c.strokeRect(boardX - 3, boardY - 3, Double(Self.cols) * Self.cell + 6, Double(Self.rows) * Self.cell + 6)

        let dim = phase == .over
        for r in Self.hidden..<(Self.rows + Self.hidden) {
            let py = boardY + Double(r - Self.hidden) * Self.cell
            if let clearing, clearing.rows.contains(r) {
                if Int(clearing.t * 1000 / 60) % 2 == 0 {
                    c.ink = .ink
                    c.fillRect(boardX + 1, py + 1, Double(Self.cols) * Self.cell - 2, Self.cell - 2)
                }
                continue
            }
            c.ink = dim ? .soft : .ink
            for col in 0..<Self.cols {
                if let type = board[r][col] {
                    drawCell(&c, boardX + Double(col) * Self.cell, py, Self.pattern(for: type))
                }
            }
        }

        if let p = current, phase == .running || phase == .paused {
            c.ink = .ink
            drawPiece(&c, p, y: p.y + dropDistance(), pattern: Self.ghost)
            drawPiece(&c, p, y: p.y, pattern: Self.pattern(for: p.type))
        }
        c.ink = .ink
    }

    public func preferredSize(for layout: GameLayout) -> SideSize {
        layout.wide ? SideSize(width: 292, height: 292) : SideSize(width: 300, height: 400)
    }

    public func applyLayout(_ layout: GameLayout) {
        guard layout.wide != wide else { return }
        wide = layout.wide
        if wide {
            width = 292
            height = 292
            boardX = 6
            boardY = 6
        } else {
            width = 300
            height = 400
            boardX = 10
            boardY = 108
        }
    }

    public func sideSize(_ side: GameSide) -> SideSize? {
        wide ? SideSize(width: 100, height: 150) : nil
    }

    public func renderSide(_ side: GameSide, into c: inout PixelCanvas, now: Double) {
        c.clear()
        guard wide else { return }
        switch side {
        case .leading:
            drawPanel(&c, cx: 50, label: words.hold, type: holdType, dim: !canHold)
            c.ink = .ink
            c.drawText(words.level, 50, 104, scale: 2)
            c.drawText(String(level), 50, 120, scale: 3)
        case .trailing:
            drawPanel(&c, cx: 50, label: words.next, type: nextType, dim: false)
            c.ink = .ink
            c.drawText(words.lines, 50, 104, scale: 2)
            c.drawText(String(lines), 50, 120, scale: 3)
        }
    }

    public func render(into c: inout PixelCanvas, now: Double) {
        c.clear()
        drawBoard(&c)
        if !wide {
            drawPanel(&c, cx: Self.leftCX, label: words.hold, type: holdType, dim: !canHold)
            drawStats(&c)
            drawPanel(&c, cx: Self.rightCX, label: words.next, type: nextType, dim: false)
        }

        let top: Double = wide ? 90 : 180
        switch phase {
        case .ready:
            c.drawMessage(centerX: width / 2, top: top, title: "Polyfall", lines: [MessageLine(words.tapToStart, blink: true)], time: now)
        case .paused:
            c.drawMessage(centerX: width / 2, top: top, title: words.paused, lines: [MessageLine(words.tapToResume)], time: now)
        case .over:
            var msg: [MessageLine] = []
            if record { msg.append(MessageLine(words.newHighScore, blink: true)) }
            msg.append(MessageLine(words.tapToRestart))
            c.drawMessage(centerX: width / 2, top: top, title: words.gameOver, lines: msg, time: now)
        case .running:
            break
        }
    }
}
