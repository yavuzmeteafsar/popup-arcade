import SwiftUI
import ArcadeKit

struct GameScreen: View {
    let entry: CatalogEntry

    @Environment(ScoreStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    @Environment(\.displayScale) private var displayScale
    @State private var session: GameSession?
    @State private var runner: GameRunner?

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
        let textLines = ceil(CGFloat(entry.info.controls.count) * 7.2 / max(80, size.width - 48))
        let buttonHeight: CGFloat = game.buttons.isEmpty ? 0 : 64
        let overhead = 38 + 24 + buttonHeight + textLines * 16 + 24
        let stackArea = CGSize(width: size.width - 24, height: max(1, size.height - overhead))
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
            guard sideScale > stackScale * 1.05 else { return stack }
        }
        let sideFit = FitRect(container: sideArea, content: CGSize(width: sideContent.width, height: sideContent.height), pixel: pixel)
        return Arrangement(sides: true, panel: panel, pad: pad, top: 12 + sideFit.origin.y, layout: sideLayout)
    }

    var body: some View {
        let palette = Palette.current(scheme)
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
                                    StatBlock(label: "Score", value: entry.info.format(session.score), unit: unit)
                                    StatBlock(label: "Best", value: session.high.map(entry.info.format) ?? "-", unit: unit)
                                    Spacer(minLength: 0)
                                }
                                .frame(width: plan.panel)
                                .padding(.leading, plan.pad)
                                .padding(.top, plan.top)
                                GameCanvasView(runner: runner, title: entry.info.name)
                                    .padding(12)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                VStack(spacing: 20 * unit / 2) {
                                    SideCanvasView(runner: runner, side: .trailing)
                                    controls(runner, stacked: true, compact: plan.compact)
                                    Spacer(minLength: 0)
                                }
                                .frame(width: plan.panel)
                                .padding(.trailing, plan.pad)
                                .padding(.top, plan.top)
                            }
                        } else {
                            VStack(spacing: 0) {
                                ScoreBar(info: entry.info, session: session, vertical: false)
                                    .padding(.horizontal, 16)
                                    .padding(.top, 8)
                                GameCanvasView(runner: runner, title: entry.info.name)
                                    .padding(12)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                controls(runner, stacked: false, compact: false)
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
        .foregroundStyle(palette.ink)
        .background(palette.bg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .onAppear(perform: begin)
        .onDisappear {
            runner?.suspend()
            session?.flush()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                runner?.start()
            } else {
                runner?.suspend()
            }
        }
    }

    private func begin() {
        if runner == nil {
            let session = GameSession(info: entry.info, store: store)
            self.session = session
            runner = GameRunner(game: entry.make(session))
        }
        runner?.start()
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .bold))
                    .frame(width: 20, height: 20)
            }
            .buttonStyle(PixelButtonStyle())
            .accessibilityLabel("Back to games")
            ViewThatFits(in: .horizontal) {
                PixelText(entry.info.name, scale: 3)
                PixelText(entry.info.name, scale: 2)
            }
            .frame(maxWidth: .infinity)
            Color.clear
                .frame(width: 48, height: 1)
        }
        .avoidingWindowControls()
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func controls(_ runner: GameRunner, stacked: Bool, compact: Bool) -> some View {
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
                            PixelText(button.label, scale: compact ? 1 : 2)
                        }
                        .buttonStyle(PixelButtonStyle(isOn: button.isOn))
                        .accessibilityLabel(button.label)
                        .accessibilityAddTraits(button.isOn ? .isSelected : [])
                    }
                }
            }
            Text(entry.info.controls)
                .font(compact ? .caption2.monospaced() : .footnote.monospaced())
                .multilineTextAlignment(.center)
                .opacity(0.7)
                .padding(.horizontal, stacked ? 0 : 24)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct StatBlock: View {
    let label: String
    let value: String
    let unit: CGFloat

    var body: some View {
        VStack(spacing: 4 * unit) {
            PixelText(label, scale: max(2, (2 * unit).rounded()))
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

    var body: some View {
        Group {
            if vertical {
                VStack(alignment: .leading, spacing: 12) {
                    stat("Score", info.format(session.score))
                    stat("Best", session.high.map(info.format) ?? "—")
                }
            } else {
                HStack {
                    stat("Score", info.format(session.score))
                    Spacer()
                    stat("Best", session.high.map(info.format) ?? "—")
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func stat(_ label: String, _ value: String) -> some View {
        HStack(spacing: 8) {
            PixelText(label, scale: 2)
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
