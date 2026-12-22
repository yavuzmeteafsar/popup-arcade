import Foundation

public final class Pingpix: ArcadeGame {
    public var language: Language = .en
    private var words: GameText { GameText(language) }
    public var needsFullFrameRate: Bool { phase == .running }

    public static let info = GameInfo(
        id: "pingpix",
        name: "Pingpix",
        icon: "pingpix",
        guide: GameGuide(
            goal: Phrase("Each return is +1, each point is +5. You have three lives.", "Her karşılama +1, her sayı +5. Üç canın var."),
            hints: [
                GameHint("dragSide", label: Phrase("Move paddle", "Raketi oynat"), detail: Phrase("Drag sideways to move your paddle", "Raketini oynatmak için sağa sola kaydır")),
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

    struct Ball {
        var x: Double
        var y: Double
        var vx: Double
        var vy: Double
    }

    static let top: Double = 34
    static let bottom: Double = 440
    static let paddleL: Double = 56
    static let paddleT: Double = 8
    static let playerY: Double = bottom - 24 - paddleT
    static let cpuY: Double = top + 16
    static let ballSize: Double = 8
    static let wall: Double = 6
    static let pointerSpeed: Double = 1100
    static let ballStart: Double = 252
    static let ballStep: Double = 17
    static let ballMax: Double = 630
    static let maxBounce: Double = 60 * Double.pi / 180
    static let serveDelay: Double = 0.8
    static let restartDelay: Double = 0.35
    static let lives = 3
    static let returnPoints = 1
    static let rallyPoints = 5

    static let heart = Pixels.icons["heart"] ?? PixelGrid(["#"])

    public static func cpuSpeed(_ pointsWon: Int) -> Double {
        min(330, 180 + Double(pointsWon) * 16)
    }

    public static func bounceVelocity(speed: Double, offset: Double, direction: Double) -> (vx: Double, vy: Double) {
        let clamped = max(-1, min(1, offset))
        let angle = clamped * maxBounce
        return (speed * sin(angle), direction * speed * cos(angle))
    }

    private let scores: ScoreSink
    private let feedback = FeedbackQueue()
    private var rng: GameRandom

    private(set) var phase: Phase = .ready
    private var overAt: Double = 0
    private(set) var playerX: Double = 0
    private(set) var cpuX: Double = 0
    private(set) var ball = Ball(x: 0, y: 0, vx: 0, vy: 0)
    private(set) var speed: Double = 252
    private var serveAt: Double = 0
    private(set) var livesLeft = 3
    private(set) var pointsWon = 0
    private(set) var score = 0
    private var record = false
    private var cpuError: Double = 0
    private var pointerX: Double?

    public init(scores: ScoreSink, rng: GameRandom = GameRandom()) {
        self.scores = scores
        self.rng = rng
        scores.setMode(nil)
        reset(now: 0)
    }

    private func clampPaddle(_ v: Double) -> Double {
        max(Self.wall, min(width - Self.wall - Self.paddleL, v))
    }

    private func serve(now: Double) {
        speed = Self.ballStart
        ball = Ball(x: width / 2 - Self.ballSize / 2, y: (Self.top + Self.bottom) / 2 - Self.ballSize / 2, vx: 0, vy: 0)
        serveAt = now + Self.serveDelay
        cpuError = rng.double(-1, 1) * 20
    }

    private func launch() {
        let angle = rng.double(-1, 1) * (Double.pi / 6)
        ball.vx = speed * sin(angle)
        ball.vy = speed * cos(angle)
    }

    private func reset(now: Double) {
        playerX = (width - Self.paddleL) / 2
        cpuX = playerX
        livesLeft = Self.lives
        pointsWon = 0
        score = 0
        record = false
        scores.setScore(0)
        serve(now: now)
    }

    private func addScore(_ points: Int) {
        score += points
        scores.setScore(score)
        if scores.submit(score) { record = true }
    }

    private func movePlayer(_ dt: Double) {
        guard let pointerX else { return }
        let target = clampPaddle(pointerX - Self.paddleL / 2)
        let step = Self.pointerSpeed * dt
        playerX = abs(target - playerX) <= step ? target : playerX + (target > playerX ? step : -step)
    }

    private func moveCpu(_ dt: Double) {
        let center = cpuX + Self.paddleL / 2
        let target = ball.vy < 0 ? ball.x + Self.ballSize / 2 + cpuError : width / 2
        let step = Self.cpuSpeed(pointsWon) * dt
        let delta = target - center
        cpuX = clampPaddle(cpuX + max(-step, min(step, delta)))
    }

    private func paddleHit(_ paddleX: Double, direction: Double) {
        let offset = (ball.x + Self.ballSize / 2 - (paddleX + Self.paddleL / 2)) / (Self.paddleL / 2)
        speed = min(Self.ballMax, speed + Self.ballStep)
        let v = Self.bounceVelocity(speed: speed, offset: offset, direction: direction)
        ball.vx = v.vx
        ball.vy = v.vy
    }

    func step(_ dt: Double, now: Double) {
        movePlayer(dt)
        if now < serveAt {
            moveCpu(dt)
            return
        }
        if ball.vx == 0 && ball.vy == 0 { launch() }
        moveCpu(dt)

        ball.x += ball.vx * dt
        ball.y += ball.vy * dt

        if ball.x < Self.wall {
            ball.x = Self.wall
            ball.vx = abs(ball.vx)
            feedback.play(.wall)
        } else if ball.x + Self.ballSize > width - Self.wall {
            ball.x = width - Self.wall - Self.ballSize
            ball.vx = -abs(ball.vx)
            feedback.play(.wall)
        }

        let s = Self.ballSize
        if ball.vy > 0
            && ball.y + s >= Self.playerY
            && ball.y <= Self.playerY + Self.paddleT
            && ball.x + s >= playerX
            && ball.x <= playerX + Self.paddleL {
            ball.y = Self.playerY - s
            paddleHit(playerX, direction: -1)
            addScore(Self.returnPoints)
            feedback.send(.tap)
            feedback.play(.pong)
        } else if ball.vy < 0
            && ball.y <= Self.cpuY + Self.paddleT
            && ball.y + s >= Self.cpuY
            && ball.x + s >= cpuX
            && ball.x <= cpuX + Self.paddleL {
            ball.y = Self.cpuY + Self.paddleT
            paddleHit(cpuX, direction: 1)
            feedback.play(.pongHi)
            cpuError = rng.double(-1, 1) * (20 + Double(pointsWon) * 2)
        }

        if ball.y > height {
            livesLeft -= 1
            feedback.send(.failure)
            feedback.play(.life)
            if livesLeft <= 0 {
                phase = .over
                overAt = now
                feedback.finish(record: record, after: 0.35)
                scores.flush()
                return
            }
            serve(now: now)
        } else if ball.y + s < Self.top {
            pointsWon += 1
            addScore(Self.rallyPoints)
            feedback.send(.success)
            feedback.play(.point)
            serve(now: now)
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
            serveAt = max(serveAt, now)
        case .over:
            guard now - overAt >= Self.restartDelay else { return }
            reset(now: now)
            phase = .running
        case .ready:
            reset(now: now)
            phase = .running
        }
    }

    public func handle(_ event: InputEvent, now: Double) {
        switch event {
        case .down(let point):
            pointerX = point.x
            start(now: now)
        case .moved(let point):
            pointerX = point.x
        case .up, .cancelled:
            pointerX = nil
        case .button:
            break
        }
    }

    public func suspend(now: Double) {
        pointerX = nil
        if phase == .running { phase = .paused }
        scores.flush()
    }

    public func drainFeedback() -> [Feedback] {
        feedback.drain()
    }

    public func drainSounds() -> [SoundCue] {
        feedback.drainSounds()
    }

    private func drawCourt(_ c: inout PixelCanvas) {
        c.ink = .ink
        c.fillRect(0, Self.top - 4, 2, Self.bottom - Self.top + 4)
        c.fillRect(width - 2, Self.top - 4, 2, Self.bottom - Self.top + 4)
        c.ink = .soft
        var gx: Double = 2
        while gx < width - 2 {
            c.fillRect(gx, Self.top - 4, 6, 2)
            c.fillRect(gx, Self.bottom - 2, 6, 2)
            gx += 12
        }
        let mid = ((Self.top + Self.bottom) / 2).rounded() - 1
        var x: Double = 8
        while x < width - 8 {
            c.fillRect(x, mid, 8, 2)
            x += 16
        }
        c.ink = .ink
    }

    private func drawHud(_ c: inout PixelCanvas) {
        c.ink = .ink
        let w = c.drawText(words.you, 16, 8, scale: 2, align: .left)
        c.drawText(String(pointsWon), 16 + w + 10, 8, scale: 2, align: .left)
        let heartsLeft = width - 16 - Double(Self.lives) * 18
        c.drawText(words.lives, heartsLeft - 8, 8, scale: 2, align: .right)
        for i in 0..<Self.lives {
            c.ink = i < livesLeft ? .ink : .soft
            c.drawGrid(Self.heart, heartsLeft + Double(i) * 18 + 4, 9, scale: 2)
        }
        c.ink = .ink
    }

    public func render(into c: inout PixelCanvas, now: Double) {
        c.clear()
        drawCourt(&c)
        drawHud(&c)
        c.ink = .ink
        c.fillRect(playerX.rounded(), Self.playerY, Self.paddleL, Self.paddleT)
        c.fillRect(cpuX.rounded(), Self.cpuY, Self.paddleL, Self.paddleT)
        let waiting = phase == .running && now < serveAt && Int(now * 1000 / 150) % 2 == 1
        if phase != .over && !waiting {
            c.fillRect(ball.x.rounded(), ball.y.rounded(), Self.ballSize, Self.ballSize)
        }
        switch phase {
        case .ready:
            c.drawMessage(centerX: width / 2, top: 150, title: "Pingpix", lines: [MessageLine(words.tapToStart, blink: true)], time: now)
        case .paused:
            c.drawMessage(centerX: width / 2, top: 150, title: words.paused, lines: [MessageLine(words.tapToResume)], time: now)
        case .over:
            var lines: [MessageLine] = []
            if record { lines.append(MessageLine(words.newHighScore, blink: true)) }
            lines.append(MessageLine(words.tapToRestart))
            c.drawMessage(centerX: width / 2, top: 150, title: words.gameOver, lines: lines, time: now)
        case .running:
            break
        }
    }
}
