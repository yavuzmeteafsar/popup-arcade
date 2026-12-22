import SwiftUI
import ArcadeKit

struct HintStrip: View {
    let hints: [GameHint]
    let language: Language

    var body: some View {
        HStack(alignment: .top, spacing: 4) {
            ForEach(hints) { hint in
                HintCell(hint: hint, language: language)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: 520)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}

struct HintColumn: View {
    static let spacing: CGFloat = 12
    static let cellHeight: CGFloat = 58

    let hints: [GameHint]
    let language: Language
    let columns: Int

    static func height(count: Int, columns: Int) -> CGFloat {
        let rows = CGFloat((count + columns - 1) / columns)
        return rows * cellHeight + max(0, rows - 1) * spacing
    }

    private var rows: [[GameHint]] {
        stride(from: 0, to: hints.count, by: columns).map { start in
            Array(hints[start..<min(start + columns, hints.count)])
        }
    }

    var body: some View {
        VStack(spacing: Self.spacing) {
            ForEach(rows.indices, id: \.self) { index in
                HStack(alignment: .top, spacing: 4) {
                    ForEach(rows[index]) { hint in
                        HintCell(hint: hint, language: language)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}

private struct HintCell: View {
    let hint: GameHint
    let language: Language

    var body: some View {
        VStack(spacing: 4) {
            PixelIcon(name: hint.icon, scale: 2)
                .frame(height: 34)
            Text(hint.label.text(language))
                .font(.caption.monospaced().weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(hint.detail.text(language))
    }
}

struct GuideCard: View {
    let info: GameInfo
    let strings: Strings
    let close: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = Palette.current(scheme)
        ZStack {
            palette.bg.opacity(0.85)
                .ignoresSafeArea()
                .onTapGesture(perform: close)
                .accessibilityHidden(true)
            ViewThatFits(in: .vertical) {
                content
                ScrollView { content }
            }
            .frame(maxWidth: 400)
            .foregroundStyle(palette.ink)
            .background(palette.bg)
            .overlay(Rectangle().strokeBorder(palette.ink, lineWidth: 2))
            .padding(20)
        }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, close)
    }

    private var iconWidth: CGFloat {
        let widest = info.guide.hints.compactMap { Pixels.icons[$0.icon]?.width }.max() ?? 16
        return CGFloat(widest) * 2.5
    }

    private var content: some View {
        VStack(spacing: 20) {
            PixelText(strings.howToPlay, scale: 3, language: strings.language)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 8)
            Text(info.guide.goal.text(strings.language))
                .font(.subheadline.monospaced())
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 16) {
                ForEach(info.guide.hints) { hint in
                    HStack(spacing: 14) {
                        PixelIcon(name: hint.icon, scale: 2.5)
                            .frame(width: iconWidth)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(hint.label.text(strings.language))
                                .font(.subheadline.monospaced().weight(.bold))
                            Text(hint.detail.text(strings.language))
                                .font(.footnote.monospaced())
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let credit = info.guide.credit {
                Text(credit.text(strings.language))
                    .font(.caption.monospaced())
                    .multilineTextAlignment(.center)
                    .opacity(0.7)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button(action: close) {
                PixelText(strings.gotIt, scale: 2, language: strings.language)
            }
            .buttonStyle(PixelButtonStyle(isOn: true))
            .accessibilityLabel(strings.gotIt)
        }
        .padding(20)
    }
}
