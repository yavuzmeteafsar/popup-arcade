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
        for ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -!:." {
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
        for key in ["cabinet", "joystick", "hopproo", "polyfall", "flagfield", "flag", "mineSmall", "star", "heart", "coin", "sparkle"] {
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
