import QuartzCore
import Observation
import ArcadeKit

@Observable
final class GameRunner {
    let game: ArcadeGame
    @ObservationIgnored private(set) var canvas: PixelCanvas
    @ObservationIgnored private(set) var sides: [GameSide: PixelCanvas] = [:]
    @ObservationIgnored private var layout: GameLayout?
    private(set) var layoutVersion = 0
    private(set) var frame = 0
    private(set) var buttons: [GameButton]

    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var proxy: DisplayLinkProxy?
    @ObservationIgnored private var last: CFTimeInterval = 0
    private let haptics = Haptics()

    init(game: ArcadeGame) {
        self.game = game
        canvas = PixelCanvas(width: game.width, height: game.height)
        buttons = game.buttons
        redraw(now: CACurrentMediaTime())
    }

    deinit {
        link?.invalidate()
    }

    func start() {
        guard link == nil else { return }
        let proxy = DisplayLinkProxy(owner: self)
        let link = CADisplayLink(target: proxy, selector: #selector(DisplayLinkProxy.step(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        self.proxy = proxy
        self.link = link
        last = 0
        haptics.prepare()
    }

    func stop() {
        link?.invalidate()
        link = nil
        proxy = nil
    }

    func suspend() {
        let now = CACurrentMediaTime()
        game.suspend(now: now)
        redraw(now: now)
        stop()
    }

    func send(_ event: InputEvent) {
        let now = CACurrentMediaTime()
        game.handle(event, now: now)
        redraw(now: now)
    }

    fileprivate func step(_ now: CFTimeInterval) {
        let dt = last == 0 ? 0 : now - last
        last = now
        game.tick(dt: dt, now: now)
        redraw(now: now)
    }

    func apply(_ next: GameLayout) {
        guard next != layout else { return }
        layout = next
        game.applyLayout(next)
        layoutVersion &+= 1
        redraw(now: CACurrentMediaTime())
    }

    private func redraw(now: CFTimeInterval) {
        if canvas.width != game.width || canvas.height != game.height {
            canvas = PixelCanvas(width: game.width, height: game.height)
        }
        game.render(into: &canvas, now: now)
        for side in GameSide.allCases {
            if let size = game.sideSize(side) {
                var sideCanvas = sides[side] ?? PixelCanvas(width: size.width, height: size.height)
                if sideCanvas.width != size.width || sideCanvas.height != size.height {
                    sideCanvas = PixelCanvas(width: size.width, height: size.height)
                }
                game.renderSide(side, into: &sideCanvas, now: now)
                sides[side] = sideCanvas
            } else if sides[side] != nil {
                sides[side] = nil
            }
        }
        frame &+= 1
        let current = game.buttons
        if current != buttons { buttons = current }
        haptics.play(game.drainFeedback())
    }
}

private final class DisplayLinkProxy: NSObject {
    weak var owner: GameRunner?

    init(owner: GameRunner) {
        self.owner = owner
    }

    @objc func step(_ link: CADisplayLink) {
        guard let owner else {
            link.invalidate()
            return
        }
        owner.step(link.timestamp)
    }
}
