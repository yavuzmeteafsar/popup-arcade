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

    func testAccentedGlyphsKeepBaseline() {
        for (accented, base) in [("Ç", "C"), ("Ğ", "G"), ("İ", "I"), ("Ö", "O"), ("Ş", "S"), ("Ü", "U")] {
            let grid = PixelFont.grid(for: accented)
            XCTAssertEqual(grid.height, PixelFont.glyphHeight + PixelFont.accentHeight * 2, accented)
            XCTAssertEqual(PixelFont.overhang(of: grid), PixelFont.accentHeight)
            let middle = grid.lines[PixelFont.accentHeight..<(PixelFont.accentHeight + PixelFont.glyphHeight)]
            XCTAssertEqual(Array(middle), PixelFont.grid(for: base).lines, accented)
            XCTAssertEqual(grid.width, PixelFont.grid(for: base).width)
        }
        XCTAssertEqual(PixelFont.overhang(of: PixelFont.grid(for: "AB")), 0)
    }

    func testTurkishPixelCase() {
        XCTAssertEqual(Language.tr.pixelCase("Hızlı iniş").uppercased(), "HIZLI İNİŞ")
        XCTAssertEqual(Language.en.pixelCase("Settings").uppercased(), "SETTINGS")
    }

    func testPreferredLanguage() {
        XCTAssertEqual(Language.preferred(from: ["tr-TR", "en-US"]), .tr)
        XCTAssertEqual(Language.preferred(from: ["en-TR", "tr-TR"]), .en)
        XCTAssertEqual(Language.preferred(from: ["trv-TW"]), .en)
        XCTAssertEqual(Language.preferred(from: []), .en)
    }

    func testGuidesAreComplete() {
        for info in [Hopproo.info, Polyfall.info, Flagfield.info, Noughtline.info, Laneweave.info, Pingpix.info] {
            XCTAssertFalse(info.guide.pinnedHints.isEmpty, info.id)
            XCTAssertEqual(Set(info.guide.hints.map(\.id)).count, info.guide.hints.count, info.id)
            for language in Language.allCases {
                XCTAssertFalse(info.guide.goal.text(language).isEmpty, info.id)
                for hint in info.guide.hints {
                    XCTAssertNotNil(Pixels.icons[hint.icon], hint.icon)
                    XCTAssertLessThanOrEqual(hint.label.text(language).count, info.guide.hints.count > 3 ? 8 : 14)
                    XCTAssertFalse(hint.detail.text(language).isEmpty)
                }
            }
        }
    }

    func testRunsCoverFilledCells() {
        let grid = PixelGrid(["#.##", "####"])
        var total = 0
        grid.forEachRun { _, _, length in total += length }
        XCTAssertEqual(total, 7)
    }

    func testRequiredIconsExist() {
        for key in ["cabinet", "joystick", "hopproo", "polyfall", "flagfield", "noughtline", "laneweave", "pingpix", "snake", "flag", "mineSmall", "star", "heart", "coin", "sparkle", "soundOn", "soundOff"] {
            XCTAssertNotNil(Pixels.icons[key], key)
        }
    }

    func testMessagesFitEveryCanvas() {
        for language in Language.allCases {
            let words = GameText(language)
            for line in words.messageLines {
                XCTAssertLessThanOrEqual(PixelFont.width(of: line, scale: 2) + 32, 300, line)
            }
            for title in words.messageTitles {
                XCTAssertLessThanOrEqual(PixelFont.width(of: title, scale: 3) + 32, 300, title)
            }
        }
    }

    func testLabelsFitTheirBoxes() {
        for language in Language.allCases {
            let words = GameText(language)
            func width(_ text: String) -> Double { PixelFont.width(of: text, scale: 2) }
            for tab in Noughtline.tabs(language) {
                XCTAssertLessThanOrEqual(width(tab.label) + 6, tab.w, tab.label)
            }
            for tab in Flagfield.tabs(language) {
                let label = language.pixelCase(Flagfield.modes[tab.mode]!.label.text(language))
                XCTAssertLessThanOrEqual(width(label) + 6, tab.w, label)
            }
            let flagTabs = Flagfield.tabs(language).map { $0.x + $0.w }.max() ?? 0
            for text in [words.tapToRetry, words.newBest, words.cleared] {
                XCTAssertLessThanOrEqual(flagTabs + 8 + width(text), 294, text)
            }
            for text in [words.hold, words.next, words.level, words.lines] {
                XCTAssertLessThanOrEqual(width(text), 100, text)
            }
            for text in [words.streakOver, words.youWin, words.yourTurn] {
                XCTAssertLessThanOrEqual(width("\(words.streak) 999") + width(text) + 12, 256, text)
            }
            XCTAssertLessThanOrEqual(width("X 99  O 99") + max(width(words.wins("O")), width(words.toPlay("O"))) + 12, 256)
            XCTAssertLessThanOrEqual(width("\(words.round) 99") + width("+5 \(words.winPoints) +3 \(words.drawPoints)") + 12, 268)
        }
    }

    func testTabsStayInsideTheCanvasWithoutOverlap() {
        for language in Language.allCases {
            let rows = [Noughtline.tabs(language).map { ($0.x, $0.w) }, Flagfield.tabs(language).map { ($0.x, $0.w) }]
            for row in rows {
                for (left, right) in zip(row, row.dropFirst()) {
                    XCTAssertEqual(left.0 + left.1 + 6, right.0)
                }
                XCTAssertLessThanOrEqual(row.last!.0 + row.last!.1, 300)
            }
        }
    }

    func testGameNamesStayTheSameInTurkish() {
        XCTAssertEqual(PixelFont.grid(for: Pingpix.info.name).height, PixelFont.glyphHeight)
        XCTAssertEqual(PixelFont.grid(for: Flagfield.info.name).height, PixelFont.glyphHeight)
    }

}

final class SoundTests: XCTestCase {
    func testQueueKeepsOneCuePerSoundAndDrains() {
        let queue = FeedbackQueue()
        queue.play(.move)
        queue.play(.move)
        queue.finish(record: false, after: 0.2)
        XCTAssertEqual(queue.drainSounds(), [SoundCue(.move), SoundCue(.over, delay: 0.2)])
        XCTAssertTrue(queue.drainSounds().isEmpty)
    }

    func testRecordReplacesGameOverSound() {
        let queue = FeedbackQueue()
        queue.finish(record: true)
        XCTAssertEqual(queue.drainSounds().map(\.sound), [.badge, .sparkle])
    }

    func testHardDropPlaysDrop() {
        let game = Polyfall(scores: MemoryScores(info: Polyfall.info), rng: GameRandom(seed: 7))
        game.handle(.down(PixelPoint(150, 200)), now: 0)
        game.handle(.up(PixelPoint(150, 200)), now: 0.01)
        XCTAssertTrue(game.drainSounds().isEmpty)
        game.handle(.down(PixelPoint(150, 100)), now: 1)
        game.handle(.moved(PixelPoint(150, 130)), now: 1.03)
        game.handle(.moved(PixelPoint(150, 200)), now: 1.08)
        game.handle(.up(PixelPoint(150, 200)), now: 1.09)
        XCTAssertEqual(game.drainSounds().map(\.sound), [.drop])
    }

    func testFlagfieldFlagAndReveal() {
        let game = Flagfield(scores: MemoryScores(info: Flagfield.info), rng: GameRandom(seed: 5))
        game.newGame("easy")
        game.toggleFlag(0)
        XCTAssertEqual(game.drainSounds().map(\.sound), [.flag])
        game.open(40, now: 1)
        let sounds = game.drainSounds().map(\.sound)
        XCTAssertTrue(sounds == [.reveal] || sounds.contains(.win))
    }

    func testEverySoundHasAudibleGain() {
        for sound in Sound.allCases {
            XCTAssertGreaterThan(sound.gain, 0.1)
            XCTAssertLessThanOrEqual(sound.gain, 0.7)
        }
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

    private func runningPolyfall() -> Polyfall {
        let game = Polyfall(scores: MemoryScores(info: Polyfall.info), rng: GameRandom(seed: 7))
        game.handle(.down(PixelPoint(150, 200)), now: 0)
        game.handle(.up(PixelPoint(150, 200)), now: 0.01)
        return game
    }

    private func settledCells(_ game: Polyfall) -> Int {
        game.board.joined().filter { $0 != nil }.count
    }

    func testPullHoldAndReleaseDoesNotHardDrop() {
        let game = runningPolyfall()
        game.handle(.down(PixelPoint(150, 100)), now: 1)
        game.handle(.moved(PixelPoint(150, 130)), now: 1.02)
        game.handle(.moved(PixelPoint(150, 200)), now: 1.05)
        game.handle(.up(PixelPoint(150, 200)), now: 1.2)
        XCTAssertEqual(settledCells(game), 0)
    }

    func testShortSlipDoesNotHardDrop() {
        let game = runningPolyfall()
        game.handle(.down(PixelPoint(150, 100)), now: 1)
        game.handle(.moved(PixelPoint(150, 120)), now: 1.02)
        game.handle(.moved(PixelPoint(150, 145)), now: 1.04)
        game.handle(.up(PixelPoint(150, 145)), now: 1.05)
        XCTAssertEqual(settledCells(game), 0)
    }

    func testLongDragReleasedWhileMovingDoesNotHardDrop() {
        let game = runningPolyfall()
        game.handle(.down(PixelPoint(150, 100)), now: 1)
        game.handle(.moved(PixelPoint(150, 120)), now: 1.2)
        game.handle(.moved(PixelPoint(150, 160)), now: 1.38)
        game.handle(.moved(PixelPoint(150, 220)), now: 1.4)
        game.handle(.up(PixelPoint(150, 220)), now: 1.41)
        XCTAssertEqual(settledCells(game), 0)
    }

    func testClearFlickHardDrops() {
        let game = runningPolyfall()
        game.handle(.down(PixelPoint(150, 100)), now: 1)
        game.handle(.moved(PixelPoint(150, 130)), now: 1.03)
        game.handle(.moved(PixelPoint(150, 200)), now: 1.08)
        game.handle(.up(PixelPoint(150, 200)), now: 1.09)
        XCTAssertGreaterThan(settledCells(game), 0)
    }

    func testFullFrameRateOnlyWhilePlaying() {
        let game = Polyfall(scores: MemoryScores(info: Polyfall.info), rng: GameRandom(seed: 7))
        XCTAssertFalse(game.needsFullFrameRate)
        game.handle(.down(PixelPoint(150, 200)), now: 0)
        game.handle(.up(PixelPoint(150, 200)), now: 0.01)
        XCTAssertTrue(game.needsFullFrameRate)
        game.handle(.button("pause"), now: 0.1)
        XCTAssertFalse(game.needsFullFrameRate)
        let board = Flagfield(scores: MemoryScores(info: Flagfield.info), rng: GameRandom(seed: 5))
        board.open(40, now: 0)
        XCTAssertFalse(board.needsFullFrameRate)
    }

    func testSoftDropStartsWithoutJumping() throws {
        let game = runningPolyfall()
        for i in 0..<15 { game.tick(dt: 0.05, now: Double(i) * 0.05) }
        let before = try XCTUnwrap(game.current).y
        game.handle(.down(PixelPoint(150, 100)), now: 1)
        game.handle(.moved(PixelPoint(150, 130)), now: 1.05)
        game.tick(dt: 0.016, now: 1.06)
        XCTAssertLessThanOrEqual(try XCTUnwrap(game.current).y - before, 1)
    }

    func testTouchEndsWhenPieceLocks() throws {
        let game = runningPolyfall()
        game.handle(.down(PixelPoint(150, 100)), now: 1)
        game.handle(.moved(PixelPoint(150, 130)), now: 1.05)
        var now = 1.05
        while settledCells(game) == 0 && now < 6 {
            now += 0.016
            game.tick(dt: 0.016, now: now)
        }
        let settled = settledCells(game)
        XCTAssertGreaterThan(settled, 0)
        let y = try XCTUnwrap(game.current).y
        for _ in 0..<20 {
            now += 0.016
            game.tick(dt: 0.016, now: now)
        }
        XCTAssertEqual(try XCTUnwrap(game.current).y, y)
        game.handle(.moved(PixelPoint(150, 250)), now: now + 0.02)
        game.handle(.up(PixelPoint(150, 250)), now: now + 0.03)
        XCTAssertEqual(settledCells(game), settled)
    }

    func testSoftDropIsAlwaysFasterThanGravity() {
        XCTAssertEqual(Polyfall.dropInterval(level: 1, softDrop: true), 0.07, accuracy: 0.0001)
        for level in 1...20 {
            let normal = Polyfall.dropInterval(level: level, softDrop: false)
            XCTAssertLessThanOrEqual(Polyfall.dropInterval(level: level, softDrop: true), normal / 2)
        }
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

    func testTimerStopsWhileSuspended() {
        let game = Flagfield(scores: MemoryScores(info: Flagfield.info), rng: GameRandom(seed: 5))
        game.newGame("easy")
        game.open(40, now: 10)
        XCTAssertEqual(game.phase, .playing)
        game.tick(dt: 0.016, now: 12)
        XCTAssertEqual(game.tenths, 20)
        game.suspend(now: 12)
        game.suspend(now: 20)
        game.tick(dt: 0, now: 42)
        XCTAssertEqual(game.tenths, 20)
        game.tick(dt: 0.016, now: 43)
        XCTAssertEqual(game.tenths, 30)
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

    func testLongPressSurvivesSmallDrift() {
        let game = Flagfield(scores: MemoryScores(info: Flagfield.info), rng: GameRandom(seed: 9))
        game.newGame("hard")
        let point = PixelPoint(Flagfield.boardX + 17, Flagfield.boardY + 9)
        game.handle(.down(point), now: 0)
        game.handle(.moved(PixelPoint(point.x + 6, point.y + 4)), now: 0.1)
        game.tick(dt: 0.4, now: 0.4)
        XCTAssertTrue(game.flagged[0])
    }

    func testMovingAwayCancelsThePress() {
        let game = Flagfield(scores: MemoryScores(info: Flagfield.info), rng: GameRandom(seed: 9))
        game.newGame("easy")
        let point = PixelPoint(Flagfield.boardX + 40, Flagfield.boardY + 40)
        game.handle(.down(point), now: 0)
        game.handle(.moved(PixelPoint(point.x + 30, point.y)), now: 0.1)
        game.tick(dt: 0.4, now: 0.4)
        game.handle(.up(point), now: 0.5)
        XCTAssertFalse(game.flagged.contains(true))
        XCTAssertEqual(game.phase, .ready)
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
