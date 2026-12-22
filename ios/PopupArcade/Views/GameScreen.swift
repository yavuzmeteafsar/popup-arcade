import SwiftUI
import ArcadeKit

struct GameScreen: View {
    let entry: CatalogEntry

    @Environment(ScoreStore.self) private var store
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    @Environment(\.displayScale) private var displayScale
    @State private var session: GameSession?
    @State private var runner: GameRunner?
    @State private var showingGuide = false

    init(entry: CatalogEntry) {
        self.entry = entry
    }

    private struct Arrangement: Equatable {
        let sides: Bool
        let panel: CGFloat
        var pad: CGFloat = 24
        var compact: Bool { panel < 120 }
        let top: CGFloat
        let layout: GameLayout
    }

    private func arrangement(_ size: CGSize, game: ArcadeGame, pixel: CGFloat) -> Arrangement {
        let wide = size.width > size.height
        let stackArea = CGSize(width: size.width - 24, height: max(1, size.height - 186))
        let stackLayout = GameLayout(wide: wide && !game.usesSidePanels, aspect: Double(stackArea.width / stackArea.height))
        let stack = Arrangement(sides: false, panel: 0, top: 0, layout: stackLayout)
        guard game.usesSidePanels else { return stack }

        let panel = min(240, max(72, size.width * 0.18))
        let pad: CGFloat = panel < 120 ? 8 : 24
        let sideArea = CGSize(width: size.width - panel * 2 - pad * 2 - 24, height: size.height - 24)
        guard sideArea.width >= 120, sideArea.height >= 120 else { return stack }
        let sideLayout = GameLayout(wide: true, aspect: Double(sideArea.width / sideArea.height))
        let sideContent = game.preferredSize(for: sideLayout)
        if !wide {
            let stackContent = game.preferredSize(for: stackLayout)
            let stackScale = min(stackArea.width / stackContent.width, stackArea.height / stackContent.height)
            let sideScale = min(sideArea.width / sideContent.width, sideArea.height / sideContent.height)
            guard sideScale > stackScale * 1.1 else { return stack }
        }
        let sideFit = FitRect(container: sideArea, content: CGSize(width: sideContent.width, height: sideContent.height), pixel: pixel)
        return Arrangement(sides: true, panel: panel, pad: pad, top: 12 + sideFit.origin.y, layout: sideLayout)
    }

    var body: some View {
        let palette = Palette.current(scheme)
        let t = settings.strings
        VStack(spacing: 0) {
            header
            if let runner, let session {
                GeometryReader { geo in
                    let plan = arrangement(geo.size, game: runner.game, pixel: displayScale)
                    let unit = plan.panel / 100
                    Group {
                        if plan.sides {
                            HStack(alignment: .top, spacing: 0) {
                                VStack(spacing: 20 * unit / 2) {
                                    SideCanvasView(runner: runner, side: .leading)
                                    StatBlock(label: t.score, value: entry.info.format(session.score), unit: unit, language: t.language)
                                    StatBlock(label: t.best, value: session.high.map(entry.info.format) ?? "-", unit: unit, language: t.language)
                                    Spacer(minLength: 0)
                                }
                                .frame(width: plan.panel)
                                .padding(.leading, plan.pad)
                                .padding(.top, plan.top)
                                GameCanvasView(runner: runner, title: t.gameArea(entry.info.name))
                                    .padding(12)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                VStack(spacing: 20 * unit / 2) {
                                    SideCanvasView(runner: runner, side: .trailing)
                                    controls(runner, stacked: true, compact: plan.compact, hintColumns: hintColumns(runner, plan: plan, height: geo.size.height))
                                    Spacer(minLength: 0)
                                }
                                .frame(width: plan.panel)
                                .padding(.trailing, plan.pad)
                                .padding(.top, plan.top)
                            }
                        } else {
                            VStack(spacing: 0) {
                                ScoreBar(info: entry.info, session: session, vertical: false, strings: t)
                                    .padding(.horizontal, 16)
                                    .padding(.top, 8)
                                GameCanvasView(runner: runner, title: t.gameArea(entry.info.name))
                                    .padding(12)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                controls(runner, stacked: false, compact: false, hintColumns: 1)
                                    .padding(.bottom, 12)
                            }
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .onAppear { runner.apply(plan.layout) }
                    .onChange(of: plan) { _, next in runner.apply(next.layout) }
                }
            } else {
                Spacer()
            }
        }
        .accessibilityHidden(showingGuide)
        .overlay {
            if showingGuide {
                GuideCard(info: entry.info, strings: settings.strings, close: closeGuide)
            }
        }
        .foregroundStyle(palette.ink)
        .background(palette.bg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .onAppear(perform: begin)
        .onChange(of: t.language) { _, language in runner?.setLanguage(language) }
        .onDisappear {
            runner?.suspend()
            session?.flush()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                if !showingGuide { runner?.start() }
            } else {
                runner?.suspend()
            }
        }
    }

    private func begin() {
        if runner == nil {
            let session = GameSession(info: entry.info, store: store)
            self.session = session
            let game = entry.make(session)
            game.language = settings.strings.language
            runner = GameRunner(game: game)
            showingGuide = !settings.seenGuides.contains(entry.id)
        }
        if !showingGuide { runner?.start() }
    }

    private func openGuide() {
        SoundPlayer.shared.play(.chip)
        runner?.suspend()
        showingGuide = true
    }

    private func closeGuide() {
        SoundPlayer.shared.play(.chip)
        settings.markGuideSeen(entry.id)
        showingGuide = false
        runner?.start()
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                SoundPlayer.shared.play(.chip)
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.body.weight(.bold))
                    .frame(minWidth: 20, minHeight: 20)
            }
            .buttonStyle(PixelButtonStyle())
            .accessibilityLabel(settings.strings.backToGames)
            ViewThatFits(in: .horizontal) {
                PixelText(entry.info.name, scale: 3)
                PixelText(entry.info.name, scale: 2)
            }
            .frame(maxWidth: .infinity)
            Button(action: openGuide) {
                PixelText("?", scale: 2)
                    .frame(minWidth: 20, minHeight: 20)
            }
            .buttonStyle(PixelButtonStyle())
            .accessibilityLabel(settings.strings.howToPlay)
        }
        .avoidingWindowControls()
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func hintColumns(_ runner: GameRunner, plan: Arrangement, height: CGFloat) -> Int {
        let count = entry.info.guide.pinnedHints.count
        let buttonCount = CGFloat(runner.buttons.count)
        var used = plan.top + plan.panel / 10 + buttonCount * 56
        if let side = runner.game.sideSize(.trailing) {
            used += plan.panel * CGFloat(side.height / side.width)
        }
        let limit = plan.panel >= 160 ? 3 : 2
        for columns in 1..<limit {
            if used + HintColumn.height(count: count, columns: columns) <= height { return columns }
        }
        return limit
    }

    private func controls(_ runner: GameRunner, stacked: Bool, compact: Bool, hintColumns: Int) -> some View {
        VStack(spacing: 12) {
            if !runner.buttons.isEmpty {
                let layout = stacked
                    ? AnyLayout(VStackLayout(spacing: 12))
                    : AnyLayout(HStackLayout(spacing: 12))
                layout {
                    ForEach(runner.buttons) { button in
                        Button {
                            runner.send(.button(button.id))
                        } label: {
                            PixelText(button.label, scale: compact ? 1 : 2, language: settings.strings.language)
                        }
                        .buttonStyle(PixelButtonStyle(isOn: button.isOn))
                        .accessibilityLabel(button.label)
                        .id(button.label)
                        .accessibilityAddTraits(button.isOn ? .isSelected : [])
                    }
                }
            }
            if stacked {
                HintColumn(hints: entry.info.guide.pinnedHints, language: settings.strings.language, columns: hintColumns)
            } else {
                HintStrip(hints: entry.info.guide.pinnedHints, language: settings.strings.language)
                    .padding(.horizontal, 12)
            }
        }
    }
}

private struct StatBlock: View {
    let label: String
    let value: String
    let unit: CGFloat
    let language: Language

    var body: some View {
        VStack(spacing: 4 * unit) {
            PixelText(label, scale: max(2, (2 * unit).rounded()), language: language)
                .opacity(0.6)
            PixelText(value == "—" ? "-" : value, scale: max(2, (3 * unit).rounded()))
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement()
        .accessibilityLabel("\(label) \(value)")
    }
}

private struct ScoreBar: View {
    let info: GameInfo
    let session: GameSession
    let vertical: Bool
    let strings: Strings

    var body: some View {
        Group {
            if vertical {
                VStack(alignment: .leading, spacing: 12) {
                    stat(strings.score, info.format(session.score))
                    stat(strings.best, session.high.map(info.format) ?? "—")
                }
            } else {
                HStack {
                    stat(strings.score, info.format(session.score))
                    Spacer()
                    stat(strings.best, session.high.map(info.format) ?? "—")
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func stat(_ label: String, _ value: String) -> some View {
        HStack(spacing: 8) {
            PixelText(label, scale: 2, language: strings.language)
                .opacity(0.6)
            PixelText(value == "—" ? "-" : value, scale: 2)
        }
        .accessibilityElement()
        .accessibilityLabel("\(label) \(value)")
    }
}

private extension View {
    @ViewBuilder
    func avoidingWindowControls() -> some View {
        if #available(iOS 26.0, *) {
            containerCornerOffset(.leading, sizeToFit: true)
        } else {
            self
        }
    }
}
