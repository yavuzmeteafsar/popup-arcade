import Foundation

public final class Laneweave: ArcadeGame {
    public var language: Language = .en
    private var words: GameText { GameText(language) }
    public var needsFullFrameRate: Bool { phase == .running }

    public static let info = GameInfo(
        id: "laneweave",
        name: "Laneweave",
        icon: "laneweave",
        guide: GameGuide(
            goal: Phrase("Weave through the gap in each wave of traffic.", "Her trafik dalgasındaki boşluktan geç."),
            hints: [
                GameHint("tapLeft", label: Phrase("Left", "Sol"), detail: Phrase("Tap the left side to move left", "Sola geçmek için sol yarıya dokun")),
                GameHint("tapRight", label: Phrase("Right", "Sağ"), detail: Phrase("Tap the right side to move right", "Sağa geçmek için sağ yarıya dokun")),
                GameHint("dragSide", label: Phrase("Swipe", "Kaydır"), detail: Phrase("Or swipe sideways", "İstersen sağa sola kaydır")),
            ]
        )
    )

    public let width: Double = 300
    public let height: Double = 440
    public var buttons: [GameButton] { [] }

    enum Phase {
        case ready
        case running
        case paused
        case over
    }

    struct Vehicle {
        var lane: Int
        var x: Double
        var y: Double
        var w: Double
        var h: Double
        var truck: Bool
    }

    static let lanes = 4
    static let laneW: Double = 60
    static let roadLeft: Double = 30
    static let roadRight: Double = roadLeft + Double(lanes) * laneW
    static let scale: Double = 3
    static let startSpeed: Double = 260
    static let maxSpeed: Double = 720
    static let acceleration: Double = 7
    static let scoreRate: Double = 0.05
    static let shiftSpeed: Double = 700
    static let hitPadding: Double = 5
    static let restartDelay: Double = 0.35
    static let dash: Double = 28
    static let dashGap: Double = 22
    static let swipeDistance: Double = 24

    static func vehicleRows(length: Int, cab: [Int]) -> [String] {
        let h = 10
        var rows: [String] = []
        for y in 0..<h {
            var line = ""
            for x in 0..<length {
                let wheel = (y == 0 || y == h - 1) && ((x >= 2 && x <= 4) || (x >= length - 5 && x <= length - 3))
                let inBody = y >= 1 && y <= h - 2
                let corner = (x == 0 || x == length - 1) && (y == 1 || y == h - 2)
                let edge = x == 0 || x == length - 1 || y == 1 || y == h - 2
                let windows = y >= 3 && y <= h - 4 && cab.contains(x)
                line += wheel || (inBody && !corner && (edge || windows)) ? "#" : "."
            }
            rows.append(line)
        }
        return rows
    }

    static func filled(_ rows: [String], holes: [Int]) -> [String] {
        rows.enumerated().map { y, row in
            let chars = Array(row)
            guard y != 0, y != rows.count - 1,
                  let first = chars.firstIndex(of: "#"),
                  let last = chars.lastIndex(of: "#") else { return row }
            var out = ""
            for x in 0..<chars.count {
                let inside = x >= first && x <= last
                let hole = y >= 3 && y <= rows.count - 4 && holes.contains(x)
                out.append(inside && !hole ? "#" : chars[x])
            }
            return out
        }
    }

    static func upright(_ rows: [String]) -> PixelGrid {
        let chars = rows.map { Array($0) }
        let length = chars.first?.count ?? 0
        return PixelGrid(width: chars.count, height: length) { x, y in
            chars[x][length - 1 - y] == "#"
        }
    }

    static let carRows = vehicleRows(length: 15, cab: [3, 10, 11])
    static let truckRows: [String] = {
        let trailer = vehicleRows(length: 16, cab: [5, 10])
        let cab = vehicleRows(length: 8, cab: [5])
        return trailer.enumerated().map { y, row in row + (y >= 4 && y <= 5 ? "#" : ".") + cab[y] }
    }()

    static let car = upright(carRows)
    static let player = upright(filled(vehicleRows(length: 15, cab: []), holes: [3, 10, 11]))
    static let truck = upright(truckRows)

    static let carW = Double(car.width) * scale
    static let carH = Double(car.height) * scale
    static let truckH = Double(truck.height) * scale
    static var playerY: Double { 440 - 24 - carH }

    public static func laneX(_ lane: Int) -> Double {
        roadLeft + Double(lane) * laneW + (laneW - carW) / 2
    }

    public static func waveLanes(score: Int, rng: inout GameRandom) -> [Int] {
        let maxBlocked = score < 80 ? 2 : 3
        let count = 1 + rng.int(maxBlocked)
        var order = Array(0..<lanes)
        for i in stride(from: order.count - 1, to: 0, by: -1) {
            let j = rng.int(i + 1)
            order.swapAt(i, j)
        }
        return Array(order.prefix(min(count, lanes - 1)))
    }

    private let scores: ScoreSink
    private let feedback = FeedbackQueue()
    private static let passGap: Double = 0.2
    private var passedAt: Double = 0
    private var rng: GameRandom

    private(set) var phase: Phase = .ready
    private var overAt: Double = 0
    private(set) var lane = 1
    private(set) var x: Double = 0
    private(set) var speed: Double = 260
    private var distance: Double = 0
    private(set) var score = 0
    private var nextWave: Double = 0
    private(set) var traffic: [Vehicle] = []
    private var dashOffset: Double = 0
    private var record = false
    private var touchStart: PixelPoint?
    private var touchUsed = false

    public init(scores: ScoreSink, rng: GameRandom = GameRandom()) {
        self.scores = scores
        self.rng = rng
        scores.setMode(nil)
        reset()
    }

    private func reset() {
        lane = 1
        x = Self.laneX(lane)
        speed = Self.startSpeed
        distance = 0
        score = 0
        nextWave = 200
        traffic = []
        dashOffset = 0
        record = false
        scores.setScore(0)
    }

    func shift(_ d: Int) {
        guard phase == .running else { return }
        let next = max(0, min(Self.lanes - 1, lane + d))
        if next != lane {
            lane = next
            feedback.send(.tap)
            feedback.play(.shift)
        }
    }

    private func spawnWave() {
        for l in Self.waveLanes(score: score, rng: &rng) {
            let truck = rng.chance(0.3)
            let h = truck ? Self.truckH : Self.carH
            traffic.append(Vehicle(lane: l, x: Self.laneX(l), y: -h - 10 - rng.double(0, 40), w: Self.carW, h: h, truck: truck))
        }
        nextWave = max(Self.carH * 3.2, speed * rng.double(0.75, 1.25))
    }

    func hits(_ o: Vehicle) -> Bool {
        let p = Self.hitPadding
        let py = Self.playerY
        return x + p < o.x + o.w - p
            && x + Self.carW - p > o.x + p
            && py + p < o.y + o.h - p
            && py + Self.carH - p > o.y + p
    }

    func step(_ dt: Double, now: Double) {
        speed = min(Self.maxSpeed, speed + Self.acceleration * dt)
        let dy = speed * dt
        distance += dy
        dashOffset = (dashOffset + dy).truncatingRemainder(dividingBy: Self.dash + Self.dashGap)

        let target = Self.laneX(lane)
        let move = Self.shiftSpeed * dt
        x = abs(target - x) <= move ? target : x + (target > x ? move : -move)

        nextWave -= dy
        if nextWave <= 0 { spawnWave() }
        let line = Self.playerY + Self.carH
        for i in traffic.indices {
            let before = traffic[i].y
            traffic[i].y += dy
            if before < line && traffic[i].y >= line && now - passedAt > Self.passGap {
                passedAt = now
                feedback.play(.pass)
            }
        }
        traffic.removeAll { $0.y > height + 10 }

        let next = Int(distance * Self.scoreRate)
        if next != score {
            score = next
            scores.setScore(score)
            if scores.submit(score) { record = true }
        }

        if traffic.contains(where: hits) {
            phase = .over
            overAt = now
            feedback.send(.failure)
            feedback.play(.crash)
            feedback.finish(record: record, after: 0.35)
            scores.flush()
        }
    }

    public func tick(dt: Double, now: Double) {
        guard phase == .running else { return }
        step(min(dt, 0.05), now: now)
    }

    private func start(now: Double) {
        switch phase {
        case .running:
            return
        case .paused:
            phase = .running
        case .over:
            guard now - overAt >= Self.restartDelay else { return }
            reset()
            phase = .running
        case .ready:
            reset()
            phase = .running
        }
    }

    public func handle(_ event: InputEvent, now: Double) {
        switch event {
        case .down(let point):
            if phase != .running {
                start(now: now)
                touchStart = nil
                return
            }
            touchStart = point
            touchUsed = false
        case .moved(let point):
            guard let begin = touchStart, !touchUsed else { return }
            let dx = point.x - begin.x
            if abs(dx) >= Self.swipeDistance {
                shift(dx > 0 ? 1 : -1)
                touchUsed = true
            }
        case .up(let point):
            defer { touchStart = nil }
            guard touchStart != nil, !touchUsed else { return }
            shift(point.x < width / 2 ? -1 : 1)
        case .cancelled:
            touchStart = nil
        case .button:
            break
        }
    }

    public func suspend(now: Double) {
        touchStart = nil
        if phase == .running { phase = .paused }
        scores.flush()
    }

    public func drainFeedback() -> [Feedback] {
        feedback.drain()
    }

    public func drainSounds() -> [SoundCue] {
        feedback.drainSounds()
    }

    private func drawRoad(_ c: inout PixelCanvas) {
        c.ink = .ink
        c.fillRect(Self.roadLeft - 4, 0, 2, height)
        c.fillRect(Self.roadRight + 2, 0, 2, height)
        c.ink = .soft
        let period = Self.dash + Self.dashGap
        for k in 1..<Self.lanes {
            let lx = Self.roadLeft + Double(k) * Self.laneW - 1
            var y = dashOffset - period
            while y < height {
                c.fillRect(lx, y.rounded(), 2, Self.dash)
                y += period
            }
        }
        c.ink = .ink
    }

    public func render(into c: inout PixelCanvas, now: Double) {
        c.clear()
        drawRoad(&c)
        c.ink = .ink
        for o in traffic {
            c.drawGrid(o.truck ? Self.truck : Self.car, o.x.rounded(), o.y.rounded(), scale: Self.scale)
        }
        let crashed = phase == .over && Int(now * 1000 / 200) % 2 == 1
        if !crashed {
            c.drawGrid(Self.player, x.rounded(), Self.playerY.rounded(), scale: Self.scale)
        }
        switch phase {
        case .ready:
            c.drawMessage(centerX: width / 2, top: 120, title: "Laneweave", lines: [MessageLine(words.tapToStart, blink: true)], time: now)
        case .paused:
            c.drawMessage(centerX: width / 2, top: 120, title: words.paused, lines: [MessageLine(words.tapToResume)], time: now)
        case .over:
            var lines: [MessageLine] = []
            if record { lines.append(MessageLine(words.newHighScore, blink: true)) }
            lines.append(MessageLine(words.tapToRestart))
            c.drawMessage(centerX: width / 2, top: 120, title: words.crash, lines: lines, time: now)
        case .running:
            break
        }
    }
}
