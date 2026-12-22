import Foundation

public enum Ink: Sendable, Hashable {
    case ink
    case soft
    case faint
    case bg
}

public struct DrawOp: Sendable, Equatable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double
    public var ink: Ink
}

public enum TextAlign: Sendable {
    case left
    case center
    case right
}

public struct MessageLine: Sendable {
    public var text: String
    public var blink: Bool

    public init(_ text: String, blink: Bool = false) {
        self.text = text
        self.blink = blink
    }
}

public struct PixelCanvas {
    public let width: Double
    public let height: Double
    public var ink: Ink = .ink
    public private(set) var ops: [DrawOp] = []

    public init(width: Double, height: Double) {
        self.width = width
        self.height = height
        ops.reserveCapacity(4096)
    }

    public mutating func clear() {
        ops.removeAll(keepingCapacity: true)
    }

    public mutating func fillRect(_ x: Double, _ y: Double, _ w: Double, _ h: Double) {
        guard w > 0, h > 0 else { return }
        ops.append(DrawOp(x: x, y: y, width: w, height: h, ink: ink))
    }

    public mutating func strokeRect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, size: Double = 2) {
        fillRect(x, y, w, size)
        fillRect(x, y + h - size, w, size)
        fillRect(x, y, size, h)
        fillRect(x + w - size, y, size, h)
    }

    public mutating func drawGrid(_ grid: PixelGrid, _ x: Double, _ y: Double, scale: Double) {
        grid.forEachRun { gx, gy, length in
            fillRect(x + Double(gx) * scale, y + Double(gy) * scale, Double(length) * scale, scale)
        }
    }

    @discardableResult
    public mutating func drawText(_ text: String, _ x: Double, _ y: Double, scale: Double, align: TextAlign = .center) -> Double {
        let grid = PixelFont.grid(for: text)
        let w = Double(grid.width) * scale
        let left: Double
        switch align {
        case .left: left = x
        case .center: left = x - w / 2
        case .right: left = x - w
        }
        drawGrid(grid, left.rounded(), y.rounded() - Double(PixelFont.overhang(of: grid)) * scale, scale: scale)
        return w
    }

    public mutating func drawMessage(centerX: Double, top: Double, title: String, lines: [MessageLine], time: Double) {
        let widest = lines.map { PixelFont.width(of: $0.text, scale: 2) }.max() ?? 0
        let w = max(PixelFont.width(of: title, scale: 3), widest) + 32
        let h = 21 + Double(lines.count) * 22 + 28
        let left = (centerX - w / 2).rounded()
        let saved = ink
        ink = .bg
        fillRect(left, top, w, h)
        ink = .ink
        strokeRect(left, top, w, h)
        drawText(title, centerX, top + 14, scale: 3)
        let phase = Int(time * 1000 / 400) % 2
        for (i, line) in lines.enumerated() {
            if line.blink && phase == 1 { continue }
            drawText(line.text, centerX, top + 47 + Double(i) * 22, scale: 2)
        }
        ink = saved
    }
}
