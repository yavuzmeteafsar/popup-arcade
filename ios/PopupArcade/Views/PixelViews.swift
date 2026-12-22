import SwiftUI
import ArcadeKit

struct PixelGridView: View {
    let grid: PixelGrid
    let scale: CGFloat

    var body: some View {
        Canvas { context, _ in
            var path = Path()
            grid.forEachRun { x, y, length in
                path.addRect(CGRect(x: CGFloat(x) * scale, y: CGFloat(y) * scale, width: CGFloat(length) * scale, height: scale))
            }
            context.fill(path, with: .foreground)
        }
        .frame(width: CGFloat(grid.width) * scale, height: CGFloat(grid.height) * scale)
        .accessibilityHidden(true)
    }
}

struct PixelText: View {
    let text: String
    let scale: CGFloat
    let language: Language

    init(_ text: String, scale: CGFloat = 2, language: Language = .en) {
        self.text = text
        self.scale = scale
        self.language = language
    }

    var body: some View {
        let grid = PixelFont.grid(for: language.pixelCase(text))
        PixelGridView(grid: grid, scale: scale)
            .padding(.vertical, -CGFloat(PixelFont.overhang(of: grid)) * scale)
            .accessibilityElement()
            .accessibilityLabel(text)
            .accessibilityHidden(false)
    }
}

struct PixelIcon: View {
    let name: String
    let scale: CGFloat

    var body: some View {
        if let grid = Pixels.icons[name] {
            PixelGridView(grid: grid, scale: scale)
        }
    }
}

struct PixelButtonStyle: ButtonStyle {
    var isOn: Bool
    @Environment(\.colorScheme) private var scheme

    init(isOn: Bool = false) {
        self.isOn = isOn
    }

    func makeBody(configuration: Configuration) -> some View {
        let palette = Palette.current(scheme)
        let filled = configuration.isPressed != isOn
        return configuration.label
            .foregroundStyle(filled ? palette.bg : palette.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: 44)
            .background(filled ? palette.ink : palette.bg)
            .overlay(Rectangle().strokeBorder(palette.ink, lineWidth: 2))
            .contentShape(Rectangle())
    }
}
