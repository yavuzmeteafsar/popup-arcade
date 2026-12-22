import Foundation

public final class Hopproo: ArcadeGame {
    public var language: Language = .en
    private var words: GameText { GameText(language) }
    public var needsFullFrameRate: Bool { phase == .running }

    public static let info = GameInfo(
        id: "hopproo",
        name: "Hopproo",
        icon: "hopproo",
        guide: GameGuide(
            goal: Phrase("Hop over rocks and bushes, duck under birds.", "Kaya ve çalıların üstünden zıpla, kuşların altından eğil."),
            hints: [
                GameHint("tapLeft", label: Phrase("Duck", "Eğil"), detail: Phrase("Tap or hold the left side to duck", "Eğilmek için sol yarıya dokun ya da basılı tut")),
                GameHint("tapRight", label: Phrase("Hop", "Zıpla"), detail: Phrase("Tap the right side to hop", "Zıplamak için sağ yarıya dokun")),
            ]
        )
    )

    public private(set) var width: Double = 360
    public let height: Double = 300
    public var buttons: [GameButton] { [] }

    enum Phase {
        case ready
        case running
        case paused
        case over
    }

    enum ObstacleKind {
        case rock
        case bush
        case mixed
        case bird
    }

    struct Obstacle {
        var kind: ObstacleKind
        var x: Double
        var y: Double
        var w: Double
        var h: Double
        var seed: Int
    }

    struct Cloud {
        var x: Double
        var y: Double
    }

    struct Pebble {
        var x: Double
        var y: Double
        var w: Double
    }

    static let groundY: Double = 240
    static let gravity: Double = 2800
    static let jumpVelocity: Double = 760
    static let fastFall: Double = 3
    static let startSpeed: Double = 230
    static let maxSpeed: Double = 560
    static let acceleration: Double = 5
    static let scoreRate: Double = 0.042
    static let birdMinScore = 300
    static let restartDelay: Double = 0.35
    static let hitboxPadding: Double = 5
    static let spawnGap: Double = 80
    static let duckTime: Double = 0.6

    static let playerX: Double = 36
    static let playerW: Double = 40
    static let playerH: Double = 44
    static let duckW: Double = 52
    static let duckH: Double = 26
    static let playerScale: Double = 2
    static let birdW: Double = 40
    static let birdH: Double = 24

    static let obstacleTemplates: [(ObstacleKind, Double, Double)] = [
        (.rock, 24, 18),
        (.rock, 36, 28),
        (.bush, 20, 34),
        (.bush, 40, 30),
        (.mixed, 58, 40),
    ]

    static var birdBottoms: [Double] { [groundY - 12, groundY - 32, groundY - 70] }

    static let body = [
        "..............#.#...",
        "..............#.#...",
        ".............####...",
        ".............##.##..",
        ".............######.",
        "............####....",
        "...........####.....",
        "..........#####.....",
        ".........######.#...",
        ".........#######....",
        "........#######.....",
        "........#######.....",
        ".......########.....",
        "......#########.....",
        "#....##########.....",
        "##..###########.....",
        ".#############......",
        "..###########.......",
    ]

    static let legsTucked = [
        ".......######.......",
        ".......###..##......",
        ".......##....###....",
        "......####...####...",
    ]

    static let legsStretched = [
        ".......######.......",
        "......####..........",
        "....####............",
        "..####..............",
    ]

    static let standA = PixelGrid(body + legsTucked)
    static let standB = PixelGrid(body + legsStretched)

    static let crouchA = PixelGrid([
        "...................#.#....",
        "...................#.#....",
        "..................#####...",
        "..................##.###..",
        "........###########.####..",
        "#.....###############.....",
        "##..#################.....",
        ".###################......",
        "..#################.......",
        ".......########...........",
        ".......###..###...........",
        "......####...####.........",
        "..........................",
    ])

    static let crouchB = PixelGrid([
        "...................#.#....",
        "...................#.#....",
        "..................#####...",
        "..................##.###..",
        "........###########.####..",
        "#.....###############.....",
        "##..#################.....",
        ".###################......",
        "..#################.......",
        ".......########...........",
        "......####................",
        "....####..................",
        "..........................",
    ])

    static let deadEyeStand: (Double, Double) = (15, 3)
    static let deadEyeCrouch: (Double, Double) = (20, 3)

    private let scores: ScoreSink
    private let feedback = FeedbackQueue()
    private var rng: GameRandom

    private(set) var phase: Phase = .ready
    private var overAt: Double = 0
    private var duckHeld = false
    private var duckUntil: Double = 0
    private var duckOnLand = false
    private var clock: Double = 0
    private var lift: Double = 0
    private var vy: Double = 0
    private(set) var obstacles: [Obstacle] = []
    private var clouds: [Cloud] = []
    private var pebbles: [Pebble] = []
    private(set) var speed: Double = 0
    private(set) var distance: Double = 0
    private(set) var score = 0
    private var nextSpawn: Double = 0
    private var record = false

    public init(scores: ScoreSink, rng: GameRandom = GameRandom()) {
        self.scores = scores
        self.rng = rng
        reset()
    }

    private func reset() {
        clearDuck()
        lift = 0
        vy = 0
        obstacles = []
        clouds = (0..<3).map { i in Cloud(x: 80 + Double(i) * 140, y: rng.double(24, 110)) }
        pebbles = (0..<24).map { _ in
            Pebble(x: rng.double(0, width), y: Self.groundY + rng.double(4, 14), w: rng.double(2, 6))
        }
        speed = Self.startSpeed
        distance = 0
        score = 0
        nextSpawn = 300
        record = false
        scores.setScore(0)
    }

    public var usesSidePanels: Bool { false }

    func stretchedWidth(_ layout: GameLayout) -> Double {
        layout.wide ? min(680, max(360, (height * layout.aspect).rounded())) : 360
    }

    public func preferredSize(for layout: GameLayout) -> SideSize {
        SideSize(width: stretchedWidth(layout), height: height)
    }

    public func applyLayout(_ layout: GameLayout) {
        let next = stretchedWidth(layout)
        guard next != width else { return }
        let old = width
        width = next
        if next > old {
            for i in pebbles.indices {
                pebbles[i].x = rng.double(0, next)
            }
        }
    }

    var onGround: Bool { lift == 0 }

    var duckActive: Bool { duckHeld || clock < duckUntil }

    var isDucking: Bool { duckActive && onGround }

    private func clearDuck() {
        duckHeld = false
        duckUntil = 0
        duckOnLand = false
    }

    private func startDuck(now: Double) {
        clock = now
        duckHeld = true
        duckUntil = now + Self.duckTime
        if !onGround { duckOnLand = true }
    }

    func playerRect() -> (x: Double, y: Double, w: Double, h: Double) {
        let w = isDucking ? Self.duckW : Self.playerW
        let h = isDucking ? Self.duckH : Self.playerH
        return (Self.playerX, Self.groundY - lift - h, w, h)
    }

    private func jump() {
        guard onGround else { return }
        clearDuck()
        vy = Self.jumpVelocity
        feedback.send(.tap)
        feedback.play(.hop)
    }

    private func spawn() {
        let allowBirds = score >= Self.birdMinScore
        if allowBirds && rng.chance(0.3) {
            let bottom = Self.birdBottoms[rng.int(Self.birdBottoms.count)]
            obstacles.append(Obstacle(kind: .bird, x: width + 10, y: bottom - Self.birdH, w: Self.birdW, h: Self.birdH, seed: 0))
        } else {
            let template = Self.obstacleTemplates[rng.int(Self.obstacleTemplates.count)]
            obstacles.append(Obstacle(kind: template.0, x: width + 10, y: Self.groundY - template.2, w: template.1, h: template.2, seed: rng.int(1000)))
        }
        let latest = obstacles[obstacles.count - 1]
        nextSpawn = latest.w + speed * rng.double(0.75, 1.5) + Self.spawnGap
    }

    static func intersects(_ a: (x: Double, y: Double, w: Double, h: Double), _ b: Obstacle) -> Bool {
        let p = hitboxPadding
        return a.x + p < b.x + b.w - p
            && a.x + a.w - p > b.x + p
            && a.y + p < b.y + b.h - p
            && a.y + a.h - p > b.y + p
    }

    public func tick(dt: Double, now: Double) {
        guard phase == .running else { return }
        let dt = min(dt, 0.05)
        clock = now
        speed = min(Self.maxSpeed, speed + Self.acceleration * dt)
        let dx = speed * dt
        distance += dx

        let wasAirborne = !onGround
        let gravity = duckActive && !onGround ? Self.gravity * Self.fastFall : Self.gravity
        lift += vy * dt
        vy -= gravity * dt
        if lift <= 0 {
            lift = 0
            vy = 0
            if wasAirborne && duckOnLand {
                duckOnLand = false
                duckUntil = max(duckUntil, now + Self.duckTime)
            }
        }

        nextSpawn -= dx
        if nextSpawn <= 0 { spawn() }

        for i in obstacles.indices {
            obstacles[i].x -= obstacles[i].kind == .bird ? dx + 30 * dt : dx
        }
        obstacles.removeAll { $0.x + $0.w <= -10 }

        for i in clouds.indices {
            clouds[i].x -= dx * 0.2
            if clouds[i].x < -60 {
                clouds[i].x = width + rng.double(20, 120)
                clouds[i].y = rng.double(24, 110)
            }
        }

        for i in pebbles.indices {
            pebbles[i].x -= dx
            if pebbles[i].x < -10 {
                pebbles[i].x = width + rng.double(0, 40)
                pebbles[i].y = Self.groundY + rng.double(4, 14)
            }
        }

        let nextScore = Int(distance * Self.scoreRate)
        if nextScore != score {
            score = nextScore
            scores.setScore(score)
            if scores.submit(score) { record = true }
        }

        let rect = playerRect()
        if obstacles.contains(where: { Self.intersects(rect, $0) }) {
            gameOver(now: now)
        }
    }

    private func gameOver(now: Double) {
        phase = .over
        overAt = now
        feedback.send(.failure)
        feedback.play(.crash)
        feedback.finish(record: record, after: 0.35)
        scores.flush()
    }

    private func primaryAction(now: Double) {
        switch phase {
        case .running:
            jump()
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
            if phase == .running && point.x < width / 2 {
                startDuck(now: now)
            } else {
                primaryAction(now: now)
            }
        case .moved:
            break
        case .up, .cancelled:
            duckHeld = false
        case .button:
            break
        }
    }

    public func suspend(now: Double) {
        clearDuck()
        if phase == .running { phase = .paused }
        scores.flush()
    }

    public func drainFeedback() -> [Feedback] {
        feedback.drain()
    }

    public func drainSounds() -> [SoundCue] {
        feedback.drainSounds()
    }

    public func render(into c: inout PixelCanvas, now: Double) {
        c.clear()
        c.ink = .soft
        for cloud in clouds {
            c.fillRect(cloud.x, cloud.y + 6, 46, 8)
            c.fillRect(cloud.x + 10, cloud.y, 22, 8)
        }
        c.ink = .ink
        c.fillRect(0, Self.groundY, width, 1.5)
        for p in pebbles {
            c.fillRect(p.x, p.y, p.w, 1.5)
        }
        for o in obstacles {
            if o.kind == .bird {
                drawBird(&c, o, now: now)
            } else {
                drawObstacle(&c, o)
            }
        }
        drawPlayer(&c)

        switch phase {
        case .ready:
            c.drawMessage(centerX: width / 2, top: 40, title: "Hopproo", lines: [MessageLine(words.tapToStart, blink: true)], time: now)
        case .paused:
            c.drawMessage(centerX: width / 2, top: 40, title: words.paused, lines: [MessageLine(words.tapToResume)], time: now)
        case .over:
            var lines: [MessageLine] = []
            if record { lines.append(MessageLine(words.newHighScore, blink: true)) }
            lines.append(MessageLine(words.tapToRestart))
            c.drawMessage(centerX: width / 2, top: 40, title: words.gameOver, lines: lines, time: now)
        case .running:
            break
        }
    }

    private func drawPlayer(_ c: inout PixelCanvas) {
        var r = playerRect()
        let dead = phase == .over
        let step = Int(distance / 34) % 2 == 1
        let running = phase == .running
        let crouching = isDucking && !dead
        let grid: PixelGrid
        if crouching {
            grid = running && step ? Self.crouchB : Self.crouchA
        } else {
            grid = !onGround || (running && step) ? Self.standB : Self.standA
        }
        c.ink = .ink
        c.drawGrid(grid, r.x.rounded(), r.y.rounded(), scale: Self.playerScale)
        if dead {
            r.x = r.x.rounded()
            r.y = r.y.rounded()
            let eye = crouching ? Self.deadEyeCrouch : Self.deadEyeStand
            let s = Self.playerScale
            c.ink = .bg
            c.fillRect(r.x + (eye.0 - 1) * s, r.y + (eye.1 - 1) * s, s * 3, s * 3)
            c.ink = .ink
            c.fillRect(r.x + eye.0 * s, r.y + eye.1 * s, s, s)
        }
    }

    private func drawRock(_ c: inout PixelCanvas, x: Double, w: Double, h: Double) {
        let g = Self.groundY
        c.ink = .ink
        var y: Double = 0
        while y < h {
            let k = 1 - pow((h - y) / h, 2)
            let rw = max(4, ((w * k.squareRoot()) / 2).rounded() * 2)
            c.fillRect((x + (w - rw) / 2).rounded(), g - h + y, rw, 2)
            y += 2
        }
        c.ink = .bg
        c.fillRect((x + w * 0.3).rounded(), g - h + (h * 0.3).rounded(), 4, 2)
        c.fillRect((x + w * 0.3).rounded() - 2, g - h + (h * 0.3).rounded() + 2, 2, 2)
        c.ink = .ink
    }

    private func drawBush(_ c: inout PixelCanvas, x: Double, w: Double, h: Double, seed: Int) {
        let g = Self.groundY
        c.ink = .ink
        let blades = max(3, Int(w / 4))
        for i in 0..<blades {
            let center = 1 - abs(Double(i) - Double(blades - 1) / 2) / (Double(blades) / 2)
            let jitter = Double((seed + i * 37) % 7) - 3
            let bh = max(8, (h * (0.55 + 0.45 * center) + jitter).rounded())
            let bx = (x + Double(i) * (w / Double(blades))).rounded()
            c.fillRect(bx, g - bh, 2, bh)
            c.fillRect(bx + (i % 2 == 1 ? 2 : -2), g - bh + 4, 2, 4)
        }
        c.fillRect((x - 1).rounded(), g - 6, (w + 2).rounded(), 6)
    }

    private func drawObstacle(_ c: inout PixelCanvas, _ o: Obstacle) {
        let x = o.x.rounded()
        switch o.kind {
        case .rock:
            drawRock(&c, x: x, w: o.w, h: o.h)
        case .bush:
            drawBush(&c, x: x, w: o.w, h: o.h, seed: o.seed)
        case .mixed:
            drawRock(&c, x: x, w: (o.w * 0.55).rounded(), h: (o.h * 0.6).rounded())
            drawBush(&c, x: x + (o.w * 0.5).rounded(), w: (o.w * 0.5).rounded(), h: o.h, seed: o.seed)
        case .bird:
            break
        }
    }

    private func drawBird(_ c: inout PixelCanvas, _ o: Obstacle, now: Double) {
        let flap = Int(now * 1000 / 160) % 2 == 1
        c.ink = .ink
        c.fillRect(o.x + 8, o.y + 10, 26, 7)
        c.fillRect(o.x + 2, o.y + 8, 10, 6)
        c.fillRect(o.x - 4, o.y + 11, 6, 3)
        if flap {
            c.fillRect(o.x + 14, o.y, 8, 11)
        } else {
            c.fillRect(o.x + 14, o.y + 16, 8, 8)
        }
        c.ink = .bg
        c.fillRect(o.x + 5, o.y + 9, 2, 2)
        c.ink = .ink
    }
}
