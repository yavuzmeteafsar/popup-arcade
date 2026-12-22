import Foundation

public enum Sound: String, Sendable, CaseIterable {
    case boot
    case chimeLo = "chime_lo"
    case sparkle
    case chip
    case hop
    case move
    case drop
    case clear
    case spawn
    case tap
    case reveal
    case flag
    case markX = "markx"
    case markO = "marko"
    case win
    case shift
    case pass
    case pong
    case pongHi = "pong_hi"
    case wall
    case point
    case badge
    case crash
    case over
    case life

    public var gain: Float {
        switch self {
        case .move: return 0.18
        case .pass: return 0.2
        case .wall: return 0.22
        case .spawn: return 0.25
        case .pongHi: return 0.28
        case .tap, .chip, .flag: return 0.3
        case .hop, .pong, .markX, .markO, .sparkle: return 0.35
        case .drop, .shift, .boot: return 0.4
        case .chimeLo: return 0.45
        case .reveal, .point, .life: return 0.5
        case .win, .badge, .over: return 0.55
        case .clear: return 0.6
        case .crash: return 0.7
        }
    }
}

public struct SoundCue: Sendable, Equatable {
    public let sound: Sound
    public let delay: Double

    public init(_ sound: Sound, delay: Double = 0) {
        self.sound = sound
        self.delay = delay
    }
}
