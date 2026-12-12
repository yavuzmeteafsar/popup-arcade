import Foundation

public final class Noughtline: ArcadeGame {
    public static let info = GameInfo(
        id: "noughtline",
        name: "Noughtline",
        icon: "noughtline",
        modes: [
            GameMode(id: "easy", label: "Easy"),
            GameMode(id: "normal", label: "Normal"),
            GameMode(id: "hard", label: "Hard"),
        ],
        controls: "Tap a square to place · One CPU win ends the streak"
    )

    public let width: Double = 300
    public let height: Double = 384
    public var buttons: [GameButton] { [] }

    public enum Mark: Sendable, Equatable {
        case x
        case o

        var other: Mark { self == .x ? .o : .x }
        var label: String { self == .x ? "X" : "O" }
    }

    public struct Win: Equatable {
        public let mark: Mark
        public let line: [Int]
    }

    enum Phase {
        case playing
        case roundEnd
        case over
    }

    struct Tab {
        let mode: String
        let label: String
        let x: Double
        let w: Double
    }

    struct Points {
        let win: Int
        let draw: Int
    }

    static let cell: Double = 88
    static let boardSize: Double = cell * 3
    static let boardX: Double = (300 - boardSize) / 2
    static let boardY: Double = 76
    static let lineSize: Double = 4
    static let cpuDelay: Double = 0.38
    static let restartDelay: Double = 0.35
    static let tabY: Double = 8
    static let tabH: Double = 26
    static let statusY: Double = 48
    static let footerY: Double = 356

    static let randomChance: [String: Double] = ["easy": 1, "normal": 0.25, "hard": 0]
    static let points: [String: Points] = [
        "easy": Points(win: 1, draw: 0),
        "normal": Points(win: 3, draw: 1),
        "hard": Points(win: 5, draw: 3),
    ]

    static let tabs = [
        Tab(mode: "2p", label: "2P", x: 22, w: 40),
        Tab(mode: "easy", label: "Easy", x: 68, w: 60),
        Tab(mode: "normal", label: "Normal", x: 134, w: 84),
        Tab(mode: "hard", label: "Hard", x: 224, w: 60),
    ]

    static let lines: [[Int]] = [
        [0, 1, 2], [3, 4, 5], [6, 7, 8],
        [0, 3, 6], [1, 4, 7], [2, 5, 8],
        [0, 4, 8], [2, 4, 6],
    ]

    static let xMark = PixelGrid([
        "##.....##",
        "###...###",
        ".###.###.",
        "..#####..",
        "...###...",
        "..#####..",
        ".###.###.",
        "###...###",
        "##.....##",
    ])

    static let oMark = PixelGrid([
        "..#####..",
        ".#######.",
        "###...###",
        "##.....##",
        "##.....##",
        "##.....##",
        "###...###",
        ".#######.",
        "..#####..",
    ])

    static var lastMode = "normal"

    public static func findWin(_ board: [Mark?]) -> Win? {
        for line in lines {
            if let mark = board[line[0]], board[line[1]] == mark, board[line[2]] == mark {
                return Win(mark: mark, line: line)
            }
        }
        return nil
    }

    public static func minimax(_ board: inout [Mark?], cpu: Mark, cpuTurn: Bool, depth: Int) -> Int {
        if let win = findWin(board) {
            return win.mark == cpu ? 10 - depth : depth - 10
        }
        if board.allSatisfy({ $0 != nil }) { return 0 }
        var best = cpuTurn ? Int.min : Int.max
        for i in 0..<9 where board[i] == nil {
            board[i] = cpuTurn ? cpu : cpu.other
            let score = minimax(&board, cpu: cpu, cpuTurn: !cpuTurn, depth: depth + 1)
            board[i] = nil
            best = cpuTurn ? max(best, score) : min(best, score)
        }
        return best
    }

    public static func bestMoves(_ board: [Mark?], cpu: Mark) -> [Int] {
        var work = board
        var best = Int.min
        var moves: [Int] = []
        for i in 0..<9 where work[i] == nil {
            work[i] = cpu
            let score = minimax(&work, cpu: cpu, cpuTurn: false, depth: 1)
            work[i] = nil
            if score > best {
                best = score
                moves = [i]
            } else if score == best {
                moves.append(i)
            }
        }
        return moves
    }

    public static func chooseMove(_ board: [Mark?], mode: String, cpu: Mark = .o, rng: inout GameRandom) -> Int? {
        let free = (0..<9).filter { board[$0] == nil }
        guard !free.isEmpty else { return nil }
        if rng.chance(randomChance[mode] ?? 0) {
            return free[rng.int(free.count)]
        }
        let moves = bestMoves(board, cpu: cpu)
        return moves[rng.int(moves.count)]
    }

    private let scores: ScoreSink
    private let feedback = FeedbackQueue()
    private var rng: GameRandom

    private(set) var mode = "normal"
    private(set) var board: [Mark?] = Array(repeating: nil, count: 9)
    private(set) var turn: Mark = .x
    private(set) var phase: Phase = .playing
    private(set) var round = 0
    private(set) var score = 0
    private var record = false
    private var result: Win?
    private var gained = 0
    private var endAt: Double = 0
    private var cpuAt: Double = 0
    private var clock: Double = 0
    private var pressed: Int?
    private(set) var tally: [String: Int] = ["X": 0, "O": 0, "draw": 0]

    var vsCpu: Bool { mode != "2p" }

    public init(scores: ScoreSink, rng: GameRandom = GameRandom()) {
        self.scores = scores
        self.rng = rng
        newSession(Self.lastMode)
    }

    private func startRound() {
        board = Array(repeating: nil, count: 9)
        result = nil
        gained = 0
        turn = round % 2 == 0 ? .x : .o
        phase = .playing
        if vsCpu && turn == .o { cpuAt = clock + Self.cpuDelay }
    }

    func newSession(_ next: String) {
        mode = next
        Self.lastMode = next
        round = 0
        score = 0
        record = false
        tally = ["X": 0, "O": 0, "draw": 0]
        scores.setMode(vsCpu ? mode : nil)
        scores.setScore(0)
        startRound()
    }

    private func finishRound(_ win: Win?) {
        phase = .roundEnd
        endAt = clock
        result = win
        if !vsCpu {
            tally[win?.mark.label ?? "draw", default: 0] += 1
            feedback.send(win == nil ? .bump : .success)
            return
        }
        if let win, win.mark == .o {
            phase = .over
            scores.flush()
            feedback.send(.failure)
            return
        }
        let pts = Self.points[mode] ?? Points(win: 0, draw: 0)
        gained = win == nil ? pts.draw : pts.win
        if gained > 0 {
            score += gained
            scores.setScore(score)
            if scores.submit(score) { record = true }
        }
        feedback.send(win == nil ? .bump : .success)
    }

    @discardableResult
    func place(_ i: Int) -> Bool {
        guard phase == .playing, i >= 0, i < 9, board[i] == nil else { return false }
        board[i] = turn
        let win = Self.findWin(board)
        if win != nil || board.allSatisfy({ $0 != nil }) {
            finishRound(win)
            return true
        }
        turn = turn.other
        if vsCpu && turn == .o { cpuAt = clock + Self.cpuDelay }
        return true
    }

    func humanMove(_ i: Int) {
        guard phase == .playing else { return }
        if vsCpu && turn != .x { return }
        if place(i) { feedback.send(.tap) }
    }

    private func advance() {
        guard clock - endAt >= Self.restartDelay else { return }
        if phase == .roundEnd {
            round += 1
            startRound()
        } else if phase == .over {
            newSession(mode)
        }
    }

    private func cellAt(_ p: PixelPoint) -> Int? {
        let c = Int(((p.x - Self.boardX) / Self.cell).rounded(.down))
        let r = Int(((p.y - Self.boardY) / Self.cell).rounded(.down))
        guard c >= 0, r >= 0, c < 3, r < 3 else { return nil }
        return r * 3 + c
    }

    private func tabAt(_ p: PixelPoint) -> Tab? {
        Self.tabs.first { p.x >= $0.x && p.x < $0.x + $0.w && p.y >= Self.tabY && p.y < Self.tabY + Self.tabH }
    }

    public func tick(dt: Double, now: Double) {
        clock = now
        if phase == .playing && vsCpu && turn == .o && now >= cpuAt {
            if let move = Self.chooseMove(board, mode: mode, rng: &rng) {
                place(move)
            }
        }
    }

    public func handle(_ event: InputEvent, now: Double) {
        clock = now
        switch event {
        case .down(let point):
            if let tab = tabAt(point) {
                if tab.mode != mode {
                    newSession(tab.mode)
                    feedback.send(.selection)
                }
                return
            }
            if phase != .playing {
                advance()
                return
            }
            pressed = cellAt(point)
        case .moved(let point):
            if let i = pressed, cellAt(point) != i { pressed = nil }
        case .up(let point):
            defer { pressed = nil }
            guard let i = pressed, cellAt(point) == i else { return }
            humanMove(i)
        case .cancelled:
            pressed = nil
        case .button:
            break
        }
    }

    public func suspend(now: Double) {
        pressed = nil
        scores.flush()
    }

    public func drainFeedback() -> [Feedback] {
        feedback.drain()
    }

    private func statusText(_ now: Double) -> String {
        switch phase {
        case .over:
            return "Streak over"
        case .roundEnd:
            guard let result else { return "Draw" }
            return vsCpu ? "You win" : "\(result.mark.label) wins"
        case .playing:
            if !vsCpu { return "\(turn.label) to play" }
            if turn == .x { return "Your turn" }
            return Int(now * 1000 / 300) % 2 == 1 ? "CPU" : "CPU."
        }
    }

    private func drawTabs(_ c: inout PixelCanvas) {
        for tab in Self.tabs {
            let active = tab.mode == mode
            c.ink = .ink
            if active {
                c.fillRect(tab.x, Self.tabY, tab.w, Self.tabH)
            } else {
                c.strokeRect(tab.x, Self.tabY, tab.w, Self.tabH)
            }
            c.ink = active ? .bg : .ink
            c.drawText(tab.label, tab.x + tab.w / 2, Self.tabY + 6, scale: 2)
        }
        c.ink = .ink
    }

    private func drawBoard(_ c: inout PixelCanvas, now: Double) {
        c.ink = .ink
        for k in 1..<3 {
            let offset = Double(k) * Self.cell - Self.lineSize / 2
            c.fillRect(Self.boardX + offset, Self.boardY + 6, Self.lineSize, Self.boardSize - 12)
            c.fillRect(Self.boardX + 6, Self.boardY + offset, Self.boardSize - 12, Self.lineSize)
        }
        let winning = Set(result?.line ?? [])
        let blinkOff = Int(now * 1000 / 250) % 2 == 1
        for i in 0..<9 {
            let x = Self.boardX + Double(i % 3) * Self.cell
            let y = Self.boardY + Double(i / 3) * Self.cell
            if let mark = board[i] {
                if winning.contains(i) && blinkOff && phase != .playing { continue }
                c.ink = phase == .over && !winning.contains(i) ? .soft : .ink
                c.drawGrid(mark == .x ? Self.xMark : Self.oMark, x + 12, y + 12, scale: 7)
            } else if pressed == i && phase == .playing && (!vsCpu || turn == .x) {
                c.ink = .soft
                c.drawGrid(turn == .x ? Self.xMark : Self.oMark, x + 12, y + 12, scale: 7)
            }
        }
        c.ink = .ink
    }

    private func drawInfo(_ c: inout PixelCanvas) {
        c.ink = .ink
        if vsCpu {
            c.drawText("Streak \(score)", 22, Self.statusY, scale: 2, align: .left)
            c.drawText("Round \(round + 1)", 16, Self.footerY, scale: 2, align: .left)
            let pts = Self.points[mode] ?? Points(win: 0, draw: 0)
            c.ink = .soft
            let text = pts.draw > 0 ? "+\(pts.win) win +\(pts.draw) draw" : "+\(pts.win) win"
            c.drawText(text, width - 16, Self.footerY, scale: 2, align: .right)
        } else {
            let x = tally["X"] ?? 0
            let o = tally["O"] ?? 0
            let d = tally["draw"] ?? 0
            c.drawText("X \(x)  O \(o)", 22, Self.statusY, scale: 2, align: .left)
            c.drawText("Draws \(d)", 16, Self.footerY, scale: 2, align: .left)
        }
        c.ink = .ink
    }

    public func render(into c: inout PixelCanvas, now: Double) {
        c.clear()
        drawTabs(&c)
        drawInfo(&c)
        c.ink = .ink
        c.drawText(statusText(now), width - 22, Self.statusY, scale: 2, align: .right)
        drawBoard(&c, now: now)
        switch phase {
        case .roundEnd:
            var lines: [MessageLine] = []
            if gained > 0 { lines.append(MessageLine("+\(gained)")) }
            if record && vsCpu { lines.append(MessageLine("New high score!", blink: true)) }
            lines.append(MessageLine("Tap for next round"))
            let title: String
            if let result {
                title = vsCpu ? "You win" : "\(result.mark.label) wins"
            } else {
                title = "Draw"
            }
            c.drawMessage(centerX: width / 2, top: 140, title: title, lines: lines, time: now)
        case .over:
            var lines = [MessageLine("Streak \(score)")]
            if record { lines.append(MessageLine("New high score!", blink: true)) }
            lines.append(MessageLine("Tap to play again"))
            c.drawMessage(centerX: width / 2, top: 140, title: "CPU wins", lines: lines, time: now)
        case .playing:
            break
        }
    }
}
