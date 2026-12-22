import Foundation

public struct PixelGrid: Equatable, Sendable {
    public let lines: [String]
    public let width: Int
    public let height: Int
    private let bits: [[Bool]]
    private let runs: [Run]

    private struct Run: Equatable, Sendable {
        let x: Int
        let y: Int
        let length: Int
    }

    public init(_ lines: [String]) {
        let width = lines.map(\.count).max() ?? 0
        self.lines = lines.map { $0.padding(toLength: width, withPad: ".", startingAt: 0) }
        self.width = width
        self.height = lines.count
        let bits = self.lines.map { line in line.map { $0 == "#" } }
        self.bits = bits
        self.runs = Self.findRuns(bits)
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
        for run in runs {
            body(run.x, run.y, run.length)
        }
    }

    private static func findRuns(_ bits: [[Bool]]) -> [Run] {
        var runs: [Run] = []
        for (y, row) in bits.enumerated() {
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
                runs.append(Run(x: start, y: y, length: x - start))
            }
        }
        return runs
    }
}

private final class PixelGridCache: @unchecked Sendable {
    private let lock = NSLock()
    private var grids: [String: PixelGrid] = [:]

    func grid(for key: String, make: () -> PixelGrid) -> PixelGrid {
        lock.lock()
        defer { lock.unlock() }
        if let grid = grids[key] { return grid }
        if grids.count >= 512 { grids.removeAll(keepingCapacity: true) }
        let grid = make()
        grids[key] = grid
        return grid
    }
}

public enum PixelFont {
    public static let glyphHeight = 7
    public static let accentHeight = 3

    private static let cache = PixelGridCache()

    public static func grid(for text: String, spacing: Int = 1) -> PixelGrid {
        cache.grid(for: spacing == 1 ? text : "\(spacing)|\(text)") {
            build(text, spacing: spacing)
        }
    }

    private static func build(_ text: String, spacing: Int) -> PixelGrid {
        let blank = Pixels.font[" "] ?? PixelGrid(["...", "...", "...", "...", "...", "...", "..."])
        let characters = Array(text.uppercased())
        guard !characters.isEmpty else { return PixelGrid(Array(repeating: "", count: glyphHeight)) }
        let tall = characters.contains { Pixels.accented[$0] != nil }
        let glyphs: [[String]] = characters.map { character in
            if let accented = Pixels.accented[character] { return accented.lines }
            let base = Pixels.font[character] ?? blank
            guard tall else { return base.lines }
            let edge = Array(repeating: String(repeating: ".", count: base.width), count: accentHeight)
            return edge + base.lines + edge
        }
        let gap = String(repeating: ".", count: spacing)
        let height = tall ? glyphHeight + accentHeight * 2 : glyphHeight
        return PixelGrid((0..<height).map { y in
            glyphs.map { $0[y] }.joined(separator: gap)
        })
    }

    public static func width(of text: String, scale: Double) -> Double {
        Double(grid(for: text).width) * scale
    }

    public static func overhang(of grid: PixelGrid) -> Int {
        max(0, (grid.height - glyphHeight) / 2)
    }
}
