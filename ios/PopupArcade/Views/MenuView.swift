import SwiftUI
import ArcadeKit

struct MenuView: View {
    @Environment(ScoreStore.self) private var store
    @Environment(\.colorScheme) private var scheme
    @State private var path: [String] = []
    @State private var showingAbout = false

    init() {}

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        let palette = Palette.current(scheme)
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 28) {
                    HeroView()
                        .padding(.top, 24)
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(Catalog.games) { entry in
                            NavigationLink(value: entry.id) {
                                GameCard(info: entry.info, best: store.bestLabel(for: entry.info))
                            }
                            .buttonStyle(CardButtonStyle())
                        }
                        ForEach(Catalog.upcoming) { entry in
                            UpcomingCard(entry: entry)
                        }
                    }
                    Button {
                        showingAbout = true
                    } label: {
                        PixelText("About", scale: 2)
                    }
                    .buttonStyle(PixelButtonStyle())
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 16)
            }
            .foregroundStyle(palette.ink)
            .background(palette.bg.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { id in
                if let entry = Catalog.entry(id) {
                    GameScreen(entry: entry)
                }
            }
            .sheet(isPresented: $showingAbout) {
                AboutView()
            }
        }
    }
}

private struct GameCard: View {
    let info: GameInfo
    let best: String

    var body: some View {
        VStack(spacing: 10) {
            PixelIcon(name: info.icon, scale: 3)
            PixelText(info.name, scale: 2)
            Text(best)
                .font(.caption.monospaced())
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .opacity(0.7)
        }
        .frame(maxWidth: .infinity, minHeight: 150)
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(info.name), \(best)")
        .accessibilityAddTraits(.isButton)
    }
}

private struct UpcomingCard: View {
    let entry: UpcomingEntry
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = Palette.current(scheme)
        VStack(spacing: 10) {
            PixelIcon(name: entry.icon, scale: 3)
            PixelText(entry.name, scale: 2)
            Text("Coming soon")
                .font(.caption.monospaced())
        }
        .foregroundStyle(palette.ink.opacity(0.4))
        .frame(maxWidth: .infinity, minHeight: 150)
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .overlay(Rectangle().strokeBorder(palette.ink.opacity(0.4), style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(entry.name), coming soon")
    }
}

private struct CardButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var scheme

    func makeBody(configuration: Configuration) -> some View {
        let palette = Palette.current(scheme)
        return configuration.label
            .foregroundStyle(configuration.isPressed ? palette.bg : palette.ink)
            .background(configuration.isPressed ? palette.ink : palette.bg)
            .overlay(Rectangle().strokeBorder(palette.ink, lineWidth: 2))
            .contentShape(Rectangle())
    }
}

private struct HeroView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var twinkle = false

    private struct Decoration {
        let icon: String
        let x: CGFloat
        let y: CGFloat
        let delay: Double?
    }

    private let decorations = [
        Decoration(icon: "sparkle", x: 6, y: 10, delay: 0),
        Decoration(icon: "coin", x: 30, y: 50, delay: nil),
        Decoration(icon: "star", x: 2, y: 96, delay: nil),
        Decoration(icon: "sparkle", x: 36, y: 118, delay: 0.8),
        Decoration(icon: "heart", x: 12, y: 150, delay: nil),
    ]

    var body: some View {
        ZStack {
            PixelGridView(grid: Pixels.wordmarkStacked, scale: 3)
                .accessibilityElement()
                .accessibilityLabel("Popup Arcade")
                .accessibilityAddTraits(.isHeader)
                .accessibilityHidden(false)
                .offset(y: -20)
            HStack {
                column(mirrored: false)
                Spacer()
                column(mirrored: true)
            }
        }
        .frame(height: 190)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                twinkle = true
            }
        }
    }

    private func column(mirrored: Bool) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(decorations.indices, id: \.self) { index in
                let item = decorations[index]
                PixelIcon(name: item.icon, scale: 3)
                    .opacity(item.delay != nil && twinkle ? 0.25 : 1)
                    .offset(x: mirrored ? 36 - item.x : item.x, y: item.y)
            }
        }
        .frame(width: 60, height: 190, alignment: .topLeading)
        .accessibilityHidden(true)
    }
}
