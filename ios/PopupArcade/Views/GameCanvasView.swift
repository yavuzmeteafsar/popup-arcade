import SwiftUI
import ArcadeKit

struct FitRect {
    let origin: CGPoint
    let scale: CGFloat

    init(container: CGSize, content: CGSize, pixel: CGFloat = 1) {
        let raw = max(0.01, min(container.width / content.width, container.height / content.height))
        let whole = (raw * pixel).rounded(.down)
        let scale = whole >= 4 && whole / (raw * pixel) >= 0.85 ? whole / pixel : raw
        self.scale = scale
        origin = CGPoint(
            x: (container.width - content.width * scale) / 2,
            y: (container.height - content.height * scale) / 2
        )
    }

    func logical(_ point: CGPoint) -> PixelPoint {
        PixelPoint(Double((point.x - origin.x) / scale), Double((point.y - origin.y) / scale))
    }
}

enum PixelPainter {
    static func paint(_ ops: [DrawOp], in context: inout GraphicsContext, fit: FitRect, content: CGSize, palette: Palette, pixel: CGFloat) {
        func snap(_ value: CGFloat) -> CGFloat {
            (value * pixel).rounded() / pixel
        }
        let bounds = CGRect(
            x: snap(fit.origin.x),
            y: snap(fit.origin.y),
            width: snap(content.width * fit.scale),
            height: snap(content.height * fit.scale)
        )
        context.clip(to: Path(bounds))
        var path = Path()
        var currentInk: Ink?
        for op in ops {
            if op.ink != currentInk {
                if let ink = currentInk {
                    context.fill(path, with: .color(palette.color(ink)))
                }
                path = Path()
                currentInk = op.ink
            }
            let x0 = snap(fit.origin.x + CGFloat(op.x) * fit.scale)
            let y0 = snap(fit.origin.y + CGFloat(op.y) * fit.scale)
            let x1 = snap(fit.origin.x + CGFloat(op.x + op.width) * fit.scale)
            let y1 = snap(fit.origin.y + CGFloat(op.y + op.height) * fit.scale)
            if x1 > x0 && y1 > y0 {
                path.addRect(CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0))
            }
        }
        if let ink = currentInk {
            context.fill(path, with: .color(palette.color(ink)))
        }
    }
}

struct SideCanvasView: View {
    let runner: GameRunner
    let side: GameSide

    @Environment(\.colorScheme) private var scheme
    @Environment(\.displayScale) private var displayScale

    init(runner: GameRunner, side: GameSide) {
        self.runner = runner
        self.side = side
    }

    var body: some View {
        let tick = runner.frame
        if let canvas = runner.sides[side] {
            let palette = Palette.current(scheme)
            let content = CGSize(width: canvas.width, height: canvas.height)
            let pixel = max(displayScale, 1)
            let ops = canvas.ops
            Canvas(rendersAsynchronously: false) { context, size in
                _ = tick
                let fit = FitRect(container: size, content: content, pixel: pixel)
                PixelPainter.paint(ops, in: &context, fit: fit, content: content, palette: palette, pixel: pixel)
            }
            .aspectRatio(content.width / content.height, contentMode: .fit)
            .accessibilityHidden(true)
        }
    }
}

struct GameCanvasView: View {
    let runner: GameRunner
    let title: String

    @Environment(\.colorScheme) private var scheme
    @Environment(\.displayScale) private var displayScale
    @State private var touching = false
    @GestureState private var dragging = false

    init(runner: GameRunner, title: String) {
        self.runner = runner
        self.title = title
    }

    var body: some View {
        let tick = runner.frame
        let ops = runner.canvas.ops
        let palette = Palette.current(scheme)
        let content = CGSize(width: runner.game.width, height: runner.game.height)
        let pixel = max(displayScale, 1)

        GeometryReader { geo in
            let fit = FitRect(container: geo.size, content: content, pixel: pixel)
            Canvas(rendersAsynchronously: false) { context, _ in
                _ = tick
                PixelPainter.paint(ops, in: &context, fit: fit, content: content, palette: palette, pixel: pixel)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .updating($dragging) { _, state, _ in state = true }
                    .onChanged { value in
                        let point = fit.logical(value.location)
                        if touching {
                            runner.send(.moved(point))
                        } else {
                            touching = true
                            runner.send(.down(point))
                        }
                    }
                    .onEnded { value in
                        touching = false
                        runner.send(.up(fit.logical(value.location)))
                    }
            )
            .onChange(of: dragging) { _, isDragging in
                if !isDragging && touching {
                    touching = false
                    runner.send(.cancelled)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(title) game")
        .accessibilityAddTraits(.allowsDirectInteraction)
    }
}
