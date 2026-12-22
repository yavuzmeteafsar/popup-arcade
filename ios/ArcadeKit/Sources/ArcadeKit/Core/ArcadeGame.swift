import Foundation

public struct PixelPoint: Sendable, Equatable {
    public var x: Double
    public var y: Double

    public init(_ x: Double, _ y: Double) {
        self.x = x
        self.y = y
    }

    public static func - (lhs: PixelPoint, rhs: PixelPoint) -> PixelPoint {
        PixelPoint(lhs.x - rhs.x, lhs.y - rhs.y)
    }
}

public enum InputEvent: Sendable, Equatable {
    case down(PixelPoint)
    case moved(PixelPoint)
    case up(PixelPoint)
    case cancelled
    case button(String)
}

public enum Feedback: Sendable, Equatable {
    case tap
    case bump
    case impact
    case success
    case failure
    case selection
}

public enum ScoreOrder: Sendable {
    case higherIsBetter
    case lowerIsBetter
}

public struct GameMode: Sendable, Identifiable, Equatable {
    public let id: String
    public let label: Phrase

    public init(id: String, label: Phrase) {
        self.id = id
        self.label = label
    }
}

public struct GameButton: Sendable, Identifiable, Equatable {
    public let id: String
    public let label: String
    public let isOn: Bool

    public init(id: String, label: String, isOn: Bool = false) {
        self.id = id
        self.label = label
        self.isOn = isOn
    }
}

public struct GameInfo: Sendable {
    public let id: String
    public let name: String
    public let icon: String
    public let order: ScoreOrder
    public let modes: [GameMode]
    public let guide: GameGuide
    public let format: @Sendable (Int) -> String

    public init(
        id: String,
        name: String,
        icon: String,
        order: ScoreOrder = .higherIsBetter,
        modes: [GameMode] = [],
        guide: GameGuide,
        format: @escaping @Sendable (Int) -> String = { String($0) }
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.order = order
        self.modes = modes
        self.guide = guide
        self.format = format
    }

    public func isBetter(_ value: Int, than current: Int?) -> Bool {
        guard let current else { return true }
        switch order {
        case .higherIsBetter: return value > current
        case .lowerIsBetter: return value < current
        }
    }
}

public protocol ScoreSink: AnyObject {
    func setMode(_ mode: String?)
    func getHigh() -> Int?
    func setScore(_ value: Int)
    @discardableResult func submit(_ value: Int) -> Bool
    func flush()
}

public enum GameSide: Sendable, CaseIterable {
    case leading
    case trailing
}

public struct GameLayout: Sendable, Equatable {
    public var wide: Bool
    public var aspect: Double

    public init(wide: Bool, aspect: Double) {
        self.wide = wide
        self.aspect = aspect
    }
}

public struct SideSize: Sendable, Equatable {
    public var width: Double
    public var height: Double

    public init(width: Double, height: Double) {
        self.width = width
        self.height = height
    }
}

public protocol ArcadeGame: AnyObject {
    var language: Language { get set }
    var width: Double { get }
    var height: Double { get }
    var buttons: [GameButton] { get }
    var usesSidePanels: Bool { get }
    var needsFullFrameRate: Bool { get }
    func preferredSize(for layout: GameLayout) -> SideSize
    func applyLayout(_ layout: GameLayout)
    func sideSize(_ side: GameSide) -> SideSize?
    func renderSide(_ side: GameSide, into canvas: inout PixelCanvas, now: Double)
    func tick(dt: Double, now: Double)
    func render(into canvas: inout PixelCanvas, now: Double)
    func handle(_ event: InputEvent, now: Double)
    func suspend(now: Double)
    func drainFeedback() -> [Feedback]
    func drainSounds() -> [SoundCue]
}

public extension ArcadeGame {
    var usesSidePanels: Bool { true }
    var needsFullFrameRate: Bool { false }
    func preferredSize(for layout: GameLayout) -> SideSize { SideSize(width: width, height: height) }
    func applyLayout(_ layout: GameLayout) {}
    func sideSize(_ side: GameSide) -> SideSize? { nil }
    func renderSide(_ side: GameSide, into canvas: inout PixelCanvas, now: Double) {}
}

public final class FeedbackQueue {
    private var items: [Feedback] = []
    private var cues: [SoundCue] = []

    public init() {}

    public func send(_ feedback: Feedback) {
        items.append(feedback)
    }

    public func play(_ sound: Sound, after delay: Double = 0) {
        guard !cues.contains(where: { $0.sound == sound }) else { return }
        cues.append(SoundCue(sound, delay: delay))
    }

    public func finish(record: Bool, after delay: Double = 0) {
        if record {
            play(.badge, after: delay)
            play(.sparkle, after: delay)
        } else {
            play(.over, after: delay)
        }
    }

    public func drainSounds() -> [SoundCue] {
        defer { cues.removeAll(keepingCapacity: true) }
        return cues
    }

    public func drain() -> [Feedback] {
        defer { items.removeAll(keepingCapacity: true) }
        return items
    }
}

public struct GameRandom: RandomNumberGenerator {
    private var state: UInt64

    public init(seed: UInt64) {
        state = seed
    }

    public init() {
        var system = SystemRandomNumberGenerator()
        state = system.next()
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    public mutating func double(_ min: Double, _ max: Double) -> Double {
        Double.random(in: min..<max, using: &self)
    }

    public mutating func int(_ upperBound: Int) -> Int {
        Int.random(in: 0..<upperBound, using: &self)
    }

    public mutating func chance(_ probability: Double) -> Bool {
        Double.random(in: 0..<1, using: &self) < probability
    }
}
