import SwiftUI
import ArcadeKit

struct Palette {
    let ink: Color
    let soft: Color
    let faint: Color
    let bg: Color

    static let light = Palette(ink: Color(hex: 0x111111), soft: Color(hex: 0xD4D4D4), faint: Color(hex: 0xECECEC), bg: Color(hex: 0xFFFFFF))
    static let dark = Palette(ink: Color(hex: 0xF2F2F2), soft: Color(hex: 0x3A3A3A), faint: Color(hex: 0x232323), bg: Color(hex: 0x0D0D0D))

    static func current(_ scheme: ColorScheme) -> Palette {
        scheme == .dark ? .dark : .light
    }

    func color(_ ink: Ink) -> Color {
        switch ink {
        case .ink: return self.ink
        case .soft: return soft
        case .faint: return faint
        case .bg: return bg
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}
