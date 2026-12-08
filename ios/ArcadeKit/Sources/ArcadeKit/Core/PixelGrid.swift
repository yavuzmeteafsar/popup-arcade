import Foundation

public struct PixelGrid: Equatable, Sendable {
    public let lines: [String]
    public let width: Int
    public let height: Int
    private let bits: [[Bool]]

    public init(_ lines: [String]) {
        let width = lines.map(\.count).max() ?? 0
        self.lines = lines.map { $0.padding(toLength: width, withPad: ".", startingAt: 0) }
        self.width = width
        self.height = lines.count
        self.bits = self.lines.map { line in line.map { $0 == "#" } }
    }

    public init(width: Int, height: Int, filled: (Int, Int) -> Bool) {
        var lines: [String] = []
        lines.reserveCapacity(height)
        for y in 0..<height {
            var line = ""
            line.reserveCapacity(width)
            for x in 0..<width {
                line.append(filled(x, y) ? "#" : ".")
            }
            lines.append(line)
        }
        self.init(lines)
    }

    public func isFilled(_ x: Int, _ y: Int) -> Bool {
        guard y >= 0, y < height, x >= 0, x < width else { return false }
        return bits[y][x]
    }

    public func forEachRun(_ body: (_ x: Int, _ y: Int, _ length: Int) -> Void) {
        for y in 0..<height {
            let row = bits[y]
            var x = 0
            while x < row.count {
                if !row[x] {
                    x += 1
                    continue
                }
                let start = x
                while x < row.count && row[x] {
                    x += 1
                }
                body(start, y, x - start)
            }
        }
    }
}

public enum PixelFont {
    public static let glyphHeight = 7

    public static func grid(for text: String, spacing: Int = 1) -> PixelGrid {
        let blank = Pixels.font[" "] ?? PixelGrid(["...", "...", "...", "...", "...", "...", "..."])
        let glyphs = text.uppercased().map { Pixels.font[$0] ?? blank }
        guard !glyphs.isEmpty else { return PixelGrid(Array(repeating: "", count: glyphHeight)) }
        let gap = String(repeating: ".", count: spacing)
        var lines: [String] = []
        for y in 0..<glyphHeight {
            lines.append(glyphs.map { $0.lines[y] }.joined(separator: gap))
        }
        return PixelGrid(lines)
    }

    public static func width(of text: String, scale: Double) -> Double {
        Double(grid(for: text).width) * scale
    }
}
