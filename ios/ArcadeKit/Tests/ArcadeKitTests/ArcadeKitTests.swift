import XCTest
@testable import ArcadeKit

final class MemoryScores: ScoreSink {
    var mode: String?
    var highs: [String: Int] = [:]
    var current = 0
    let info: GameInfo

    init(info: GameInfo) {
        self.info = info
    }

    private var key: String {
        mode.map { "\(info.id):\($0)" } ?? info.id
    }

    func setMode(_ mode: String?) {
        self.mode = mode
    }

    func getHigh() -> Int? {
        highs[key]
    }

    func setScore(_ value: Int) {
        current = value
    }

    func submit(_ value: Int) -> Bool {
        guard info.isBetter(value, than: highs[key]) else { return false }
        highs[key] = value
        return true
    }

    func flush() {}
}

final class PixelTests: XCTestCase {
    func testFontCoversAllCharacters() {
        for ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -+!:." {
            XCTAssertNotNil(Pixels.font[ch], "missing glyph \(ch)")
            XCTAssertEqual(Pixels.font[ch]?.height, PixelFont.glyphHeight)
        }
    }

    func testTextGridMatchesWebLayout() {
        XCTAssertEqual(PixelFont.grid(for: "AB").width, 11)
        XCTAssertEqual(PixelFont.grid(for: "a b").width, 15)
    }

    func testRunsCoverFilledCells() {
        let grid = PixelGrid(["#.##", "####"])
        var total = 0
        grid.forEachRun { _, _, length in total += length }
        XCTAssertEqual(total, 7)
    }

    func testRequiredIconsExist() {
        for key in ["cabinet", "joystick", "hopproo", "polyfall", "flagfield", "noughtline", "laneweave", "pingpix", "snake", "flag", "mineSmall", "star", "heart", "coin", "sparkle"] {
            XCTAssertNotNil(Pixels.icons[key], key)
        }
    }

    func testMessagesFitEveryCanvas() {
        let longest = ["New high score!", "Tap to restart", "Tap to resume", "Tap to start"]
            .map { PixelFont.width(of: $0, scale: 2) }
            .max() ?? 0
        XCTAssertLessThanOrEqual(longest + 32, 300)
        XCTAssertGreaterThan(300 - 6 - PixelFont.width(of: "Tap to retry", scale: 2), 140)
    }
}

final class PolyfallTests: XCTestCase {
    func testEveryPieceHasThreeOrFiveCellsInAllRotations() {
        XCTAssertEqual(Polyfall.rotations.count, 14)
        for states in Polyfall.rotations {
            XCTAssertEqual(states.count, 4)
            for cells in states {
                XCTAssertTrue(cells.count == 3 || cells.count == 5)
            }
        }
    }

    func testTapStartsAndHardDropScores() {
        let scores = MemoryScores(info: Polyfall.info)
        let game = Polyfall(scores: scores, rng: GameRandom(seed: 7))
        game.handle(.down(PixelPoint(150, 200)), now: 1)
        game.handle(.up(PixelPoint(150, 200)), now: 1.05)
        XCTAssertEqual(game.phase, .running)
        game.handle(.down(PixelPoint(150, 150)), now: 2)
        game.handle(.moved(PixelPoint(150, 170)), now: 2.02)
        game.handle(.moved(PixelPoint(150, 230)), now: 2.05)
        game.handle(.up(PixelPoint(150, 240)), now: 2.06)
        XCTAssertGreaterThan(scores.current, 0)
    }

    func testDragMovesPieceByCells() {
        let game = Polyfall(scores: MemoryScores(info: Polyfall.info), rng: GameRandom(seed: 3))
        game.handle(.down(PixelPoint(150, 200)), now: 0)
        game.handle(.up(PixelPoint(150, 200)), now: 0.01)
        let startX = game.current?.x ?? 0
        game.handle(.down(PixelPoint(100, 250)), now: 1)
        game.handle(.moved(PixelPoint(141, 251)), now: 1.1)
        XCTAssertEqual(game.current?.x, startX + 2)
        game.handle(.up(PixelPoint(141, 251)), now: 1.2)
    }

    func testPauseButton() {
        let game = Polyfall(scores: MemoryScores(info: Polyfall.info), rng: GameRandom(seed: 1))
        game.handle(.down(PixelPoint(10, 10)), now: 0)
        game.handle(.up(PixelPoint(10, 10)), now: 0.01)
        game.handle(.button("pause"), now: 1)
        XCTAssertEqual(game.phase, .paused)
        game.handle(.button("pause"), now: 2)
        XCTAssertEqual(game.phase, .running)
    }
}

final class FlagfieldTests: XCTestCase {
    func testFirstTapIsSafeAndMineCountIsExact() {
        for seed in 1...20 {
            let game = Flagfield(scores: MemoryScores(info: Flagfield.info), rng: GameRandom(seed: UInt64(seed)))
            game.newGame("hard")
            game.open(0, now: 0)
            XCTAssertNotEqual(game.phase, .lost)
            XCTAssertEqual(game.mine.filter { $0 }.count, 40)
            XCTAssertFalse(game.mine[0])
            XCTAssertTrue(game.neighbors(0).allSatisfy { !game.mine[$0] })
        }
    }

    func testWinningRecordsLowerTimeAsBetter() {
        let scores = MemoryScores(info: Flagfield.info)
        let game = Flagfield(scores: scores, rng: GameRandom(seed: 5))
        game.newGame("easy")
        game.open(40, now: 10)
        for i in 0..<game.mine.count where !game.mine[i] && !game.revealed[i] {
            game.open(i, now: 22.5)
        }
        XCTAssertEqual(game.phase, .won)
        XCTAssertEqual(scores.highs["flagfield:easy"], 125)
        XCTAssertEqual(Flagfield.info.format(125), "12.5s")
    }

    func testLongPressFlags() {
        let game = Flagfield(scores: MemoryScores(info: Flagfield.info), rng: GameRandom(seed: 9))
        game.newGame("easy")
        let point = PixelPoint(Flagfield.boardX + 40, Flagfield.boardY + 40)
        game.handle(.down(point), now: 0)
        game.tick(dt: 0.4, now: 0.4)
        game.handle(.up(point), now: 0.5)
        XCTAssertTrue(game.flagged[10])
        XCTAssertEqual(game.phase, .ready)
    }
}

final class HopprooTests: XCTestCase {
    func testTapStartsAndDistanceGrows() {
        let scores = MemoryScores(info: Hopproo.info)
        let game = Hopproo(scores: scores, rng: GameRandom(seed: 11))
        game.handle(.down(PixelPoint(300, 100)), now: 0)
        XCTAssertEqual(game.phase, .running)
        for step in 1...30 {
            game.tick(dt: 1.0 / 60, now: Double(step) / 60)
        }
        XCTAssertGreaterThan(game.distance, 0)
    }

    func testTapLeftDucksForAFixedTime() {
        let game = Hopproo(scores: MemoryScores(info: Hopproo.info), rng: GameRandom(seed: 11))
        game.handle(.down(PixelPoint(300, 100)), now: 0)
        game.tick(dt: 1.0 / 60, now: 0.01)
        game.handle(.down(PixelPoint(40, 100)), now: 0.02)
        game.handle(.up(PixelPoint(40, 100)), now: 0.05)
        game.tick(dt: 1.0 / 60, now: 0.3)
        XCTAssertTrue(game.isDucking)
        game.tick(dt: 1.0 / 60, now: 0.7)
        XCTAssertFalse(game.isDucking)
    }

    func testHoldLeftKeepsDucking() {
        let game = Hopproo(scores: MemoryScores(info: Hopproo.info), rng: GameRandom(seed: 11))
        game.handle(.down(PixelPoint(300, 100)), now: 0)
        game.handle(.down(PixelPoint(40, 100)), now: 0.02)
        game.tick(dt: 1.0 / 60, now: 1.5)
        XCTAssertTrue(game.isDucking)
        game.handle(.up(PixelPoint(40, 100)), now: 1.6)
        game.tick(dt: 1.0 / 60, now: 1.62)
        XCTAssertFalse(game.isDucking)
    }

    func testTapRightWhileDuckingHops() {
        let game = Hopproo(scores: MemoryScores(info: Hopproo.info), rng: GameRandom(seed: 11))
        game.handle(.down(PixelPoint(300, 100)), now: 0)
        game.handle(.down(PixelPoint(40, 100)), now: 0.02)
        game.handle(.up(PixelPoint(40, 100)), now: 0.05)
        game.handle(.down(PixelPoint(300, 100)), now: 0.1)
        game.tick(dt: 1.0 / 60, now: 0.12)
        XCTAssertFalse(game.onGround)
        XCTAssertFalse(game.isDucking)
    }

    func testEventuallyCrashesWithoutInput() {
        let game = Hopproo(scores: MemoryScores(info: Hopproo.info), rng: GameRandom(seed: 2))
        game.handle(.down(PixelPoint(300, 100)), now: 0)
        var t = 0.0
        while game.phase == .running && t < 120 {
            t += 1.0 / 60
            game.tick(dt: 1.0 / 60, now: t)
        }
        XCTAssertEqual(game.phase, .over)
    }

    func testRendersInsideCanvas() {
        let game = Hopproo(scores: MemoryScores(info: Hopproo.info), rng: GameRandom(seed: 4))
        var canvas = PixelCanvas(width: game.width, height: game.height)
        game.render(into: &canvas, now: 0)
        XCTAssertFalse(canvas.ops.isEmpty)
        for op in canvas.ops {
            XCTAssertGreaterThanOrEqual(op.y, 0)
            XCTAssertLessThanOrEqual(op.y + op.height, game.height)
        }
    }
}

final class NoughtlineTests: XCTestCase {
    typealias Mark = Noughtline.Mark

    private func humanCanBeatHardCPU(_ board: [Mark?], humanTurn: Bool) -> Bool {
        if let win = Noughtline.findWin(board) { return win.mark == .x }
        if board.allSatisfy({ $0 != nil }) { return false }
        var next = board
        if humanTurn {
            for i in 0..<9 where board[i] == nil {
                next[i] = .x
                if humanCanBeatHardCPU(next, humanTurn: false) { return true }
                next[i] = nil
            }
            return false
        }
        for move in Noughtline.bestMoves(board, cpu: .o) {
            next[move] = .o
            if humanCanBeatHardCPU(next, humanTurn: true) { return true }
            next[move] = nil
        }
        return false
    }

    func testHardCPUNeverLoses() {
        let empty: [Mark?] = Array(repeating: nil, count: 9)
        XCTAssertFalse(humanCanBeatHardCPU(empty, humanTurn: true))
        XCTAssertFalse(humanCanBeatHardCPU(empty, humanTurn: false))
    }

    func testFindWinSpotsEveryLine() {
        for line in Noughtline.lines {
            var board: [Mark?] = Array(repeating: nil, count: 9)
            line.forEach { board[$0] = .o }
            XCTAssertEqual(Noughtline.findWin(board), Noughtline.Win(mark: .o, line: line))
        }
        XCTAssertNil(Noughtline.findWin([.x, .o, .x, .x, .o, .o, .o, .x, .x]))
    }

    func testCPUTakesTheWinAndBlocks() {
        let win: [Mark?] = [.o, .o, nil, .x, .x, nil, nil, nil, .x]
        XCTAssertEqual(Noughtline.bestMoves(win, cpu: .o), [2])
        let block: [Mark?] = [.x, .x, nil, nil, .o, nil, nil, nil, nil]
        XCTAssertEqual(Noughtline.bestMoves(block, cpu: .o), [2])
    }

    func testWinsAndDrawsAddStreakPoints() {
        let scores = MemoryScores(info: Noughtline.info)
        let game = Noughtline(scores: scores, rng: GameRandom(seed: 1))
        game.newSession("normal")
        for i in [0, 3, 1, 4, 2] { game.place(i) }
        XCTAssertEqual(game.score, 3)
        XCTAssertEqual(scores.highs["noughtline:normal"], 3)
        XCTAssertEqual(game.phase, .roundEnd)
    }

    func testCPUWinEndsTheStreak() {
        let scores = MemoryScores(info: Noughtline.info)
        let game = Noughtline(scores: scores, rng: GameRandom(seed: 2))
        game.newSession("hard")
        for i in [0, 3, 1, 4, 8, 5] { game.place(i) }
        XCTAssertEqual(game.phase, .over)
        XCTAssertEqual(game.score, 0)
    }

    func testTwoPlayerModeKeepsNoRecord() {
        let scores = MemoryScores(info: Noughtline.info)
        let game = Noughtline(scores: scores, rng: GameRandom(seed: 3))
        game.newSession("2p")
        XCTAssertNil(scores.mode)
        for i in [0, 3, 1, 4, 2] { game.place(i) }
        XCTAssertEqual(game.tally["X"], 1)
        XCTAssertTrue(scores.highs.isEmpty)
    }

    func testTapPlacesOnTheTouchedSquare() {
        let game = Noughtline(scores: MemoryScores(info: Noughtline.info), rng: GameRandom(seed: 4))
        game.newSession("2p")
        let center = PixelPoint(Noughtline.boardX + Noughtline.cell * 1.5, Noughtline.boardY + Noughtline.cell * 1.5)
        game.handle(.down(center), now: 1)
        game.handle(.up(center), now: 1.05)
        XCTAssertEqual(game.board[4], .x)
    }
}

final class LaneweaveTests: XCTestCase {
    func testEveryWaveLeavesALaneOpen() {
        var rng = GameRandom(seed: 7)
        for score in stride(from: 0, to: 400, by: 2) {
            for _ in 0..<50 {
                let lanes = Laneweave.waveLanes(score: score, rng: &rng)
                XCTAssertFalse(lanes.isEmpty)
                XCTAssertLessThan(lanes.count, Laneweave.lanes)
                XCTAssertEqual(Set(lanes).count, lanes.count)
                XCTAssertTrue(lanes.allSatisfy { $0 >= 0 && $0 < Laneweave.lanes })
                if score < 80 { XCTAssertLessThanOrEqual(lanes.count, 2) }
            }
        }
    }

    func testVehiclesFaceUpAndFitTheirLane() {
        XCTAssertEqual(Laneweave.car.width, 10)
        XCTAssertEqual(Laneweave.car.height, 15)
        XCTAssertGreaterThan(Laneweave.truck.height, Laneweave.car.height)
        XCTAssertLessThan(Laneweave.carW, Laneweave.laneW)
        XCTAssertLessThanOrEqual(Laneweave.laneX(Laneweave.lanes - 1) + Laneweave.carW, Laneweave.roadRight)
    }

    func testTapsOnEachSideChangeLane() {
        let game = Laneweave(scores: MemoryScores(info: Laneweave.info), rng: GameRandom(seed: 8))
        game.handle(.down(PixelPoint(150, 200)), now: 0)
        XCTAssertEqual(game.phase, .running)
        game.handle(.down(PixelPoint(250, 200)), now: 0.1)
        game.handle(.up(PixelPoint(250, 200)), now: 0.15)
        XCTAssertEqual(game.lane, 2)
        game.handle(.down(PixelPoint(40, 200)), now: 0.2)
        game.handle(.up(PixelPoint(40, 200)), now: 0.25)
        game.handle(.down(PixelPoint(40, 200)), now: 0.3)
        game.handle(.up(PixelPoint(40, 200)), now: 0.35)
        XCTAssertEqual(game.lane, 0)
        game.handle(.down(PixelPoint(100, 200)), now: 0.4)
        game.handle(.moved(PixelPoint(160, 200)), now: 0.45)
        game.handle(.up(PixelPoint(160, 200)), now: 0.5)
        XCTAssertEqual(game.lane, 1)
    }

    func testStandingStillEventuallyCrashes() {
        let scores = MemoryScores(info: Laneweave.info)
        let game = Laneweave(scores: scores, rng: GameRandom(seed: 9))
        game.handle(.down(PixelPoint(150, 200)), now: 0)
        var now = 0.0
        while game.phase == .running && now < 300 {
            now += 1.0 / 60
            game.tick(dt: 1.0 / 60, now: now)
        }
        XCTAssertEqual(game.phase, .over)
        XCTAssertGreaterThan(game.score, 0)
        XCTAssertEqual(scores.highs["laneweave"], game.score)
    }
}

final class PingpixTests: XCTestCase {
    func testBounceAngleFollowsHitOffset() {
        let straight = Pingpix.bounceVelocity(speed: 300, offset: 0, direction: -1)
        XCTAssertEqual(straight.vx, 0, accuracy: 0.0001)
        XCTAssertEqual(straight.vy, -300, accuracy: 0.0001)
        let edge = Pingpix.bounceVelocity(speed: 300, offset: 4, direction: 1)
        XCTAssertEqual(edge.vx, 300 * sin(Double.pi / 3), accuracy: 0.0001)
        XCTAssertEqual(edge.vy, 300 * cos(Double.pi / 3), accuracy: 0.0001)
    }

    func testCPUSpeedGrowsAndCaps() {
        XCTAssertEqual(Pingpix.cpuSpeed(0), 180)
        XCTAssertGreaterThan(Pingpix.cpuSpeed(3), Pingpix.cpuSpeed(2))
        XCTAssertEqual(Pingpix.cpuSpeed(100), 330)
    }

    func testServeHeadsTowardThePlayer() {
        let game = Pingpix(scores: MemoryScores(info: Pingpix.info), rng: GameRandom(seed: 10))
        game.handle(.down(PixelPoint(150, 300)), now: 0)
        game.handle(.up(PixelPoint(150, 300)), now: 0)
        game.tick(dt: 0.016, now: Pingpix.serveDelay + 0.01)
        XCTAssertGreaterThan(game.ball.vy, 0)
    }

    func testIdlePlayerRunsOutOfLives() {
        let scores = MemoryScores(info: Pingpix.info)
        let game = Pingpix(scores: scores, rng: GameRandom(seed: 11))
        game.handle(.down(PixelPoint(10, 300)), now: 0)
        game.handle(.up(PixelPoint(10, 300)), now: 0)
        var now = 0.0
        while game.phase == .running && now < 600 {
            now += 1.0 / 60
            game.tick(dt: 1.0 / 60, now: now)
        }
        XCTAssertEqual(game.phase, .over)
        XCTAssertEqual(game.livesLeft, 0)
    }
}

final class LayoutTests: XCTestCase {
    func testPolyfallMovesPanelsToTheSidesWhenWide() {
        let game = Polyfall(scores: MemoryScores(info: Polyfall.info), rng: GameRandom(seed: 12))
        XCTAssertNil(game.sideSize(.leading))
        game.applyLayout(GameLayout(wide: true, aspect: 1.6))
        XCTAssertEqual(game.width, 292)
        XCTAssertEqual(game.height, 292)
        XCTAssertEqual(game.sideSize(.leading), SideSize(width: 100, height: 150))
        XCTAssertEqual(game.sideSize(.trailing), SideSize(width: 100, height: 150))
        var side = PixelCanvas(width: 100, height: 150)
        game.renderSide(.leading, into: &side, now: 0)
        XCTAssertFalse(side.ops.isEmpty)
        game.applyLayout(GameLayout(wide: false, aspect: 0.7))
        XCTAssertEqual(game.height, 400)
        XCTAssertNil(game.sideSize(.trailing))
    }

    func testHopprooStretchesToTheWindowWithoutSidePanels() {
        let game = Hopproo(scores: MemoryScores(info: Hopproo.info), rng: GameRandom(seed: 13))
        XCTAssertFalse(game.usesSidePanels)
        game.applyLayout(GameLayout(wide: true, aspect: 2))
        XCTAssertEqual(game.width, 600)
        game.applyLayout(GameLayout(wide: true, aspect: 5))
        XCTAssertEqual(game.width, 680)
        game.applyLayout(GameLayout(wide: false, aspect: 0.6))
        XCTAssertEqual(game.width, 360)
    }
}
