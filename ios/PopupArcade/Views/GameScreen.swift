import SwiftUI
import ArcadeKit

struct GameScreen: View {
    let entry: CatalogEntry

    @Environment(ScoreStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    @State private var session: GameSession?
    @State private var runner: GameRunner?

    init(entry: CatalogEntry) {
        self.entry = entry
    }

    private struct Arrangement: Equatable {
        let wide: Bool
        let sides: Bool
        let panel: CGFloat
        let layout: GameLayout
    }

    private func arrangement(_ size: CGSize, game: ArcadeGame) -> Arrangement {
        let wide = size.width > size.height
        if wide && game.usesSidePanels {
            let panel = min(240, max(150, size.width * 0.2))
            let aspect = Double(max(1, size.width - panel * 2) / max(1, size.height))
            return Arrangement(wide: true, sides: true, panel: panel, layout: GameLayout(wide: true, aspect: aspect))
        }
        let aspect = Double(max(1, size.width - 24) / max(1, size.height - 130))
        return Arrangement(wide: wide, sides: false, panel: 0, layout: GameLayout(wide: wide, aspect: aspect))
    }

    var body: some View {
        let palette = Palette.current(scheme)
        VStack(spacing: 0) {
            header
            if let runner, let session {
                GeometryReader { geo in
                    let plan = arrangement(geo.size, game: runner.game)
                    Group {
                        if plan.sides {
                            HStack(alignment: .top, spacing: 0) {
                                VStack(alignment: .leading, spacing: 24) {
                                    ScoreBar(info: entry.info, session: session, vertical: true)
                                    SideCanvasView(runner: runner, side: .leading)
                                    Spacer(minLength: 0)
                                }
                                .frame(width: plan.panel, alignment: .leading)
                                .padding(.leading, 24)
                                .padding(.vertical, 24)
                                GameCanvasView(runner: runner, title: entry.info.name)
                                    .padding(12)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                VStack(alignment: .leading, spacing: 24) {
                                    SideCanvasView(runner: runner, side: .trailing)
                                    controls(runner, alignment: .leading)
                                    Spacer(minLength: 0)
                                }
                                .frame(width: plan.panel, alignment: .leading)
                                .padding(.trailing, 24)
                                .padding(.vertical, 24)
                            }
                        } else {
                            VStack(spacing: 0) {
                                ScoreBar(info: entry.info, session: session, vertical: false)
                                    .padding(.horizontal, 16)
                                    .padding(.top, 8)
                                GameCanvasView(runner: runner, title: entry.info.name)
                                    .padding(12)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                controls(runner, alignment: .center)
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
        ZStack {
            PixelText(entry.info.name, scale: 3)
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .bold))
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(PixelButtonStyle())
                .accessibilityLabel("Back to games")
                Spacer()
            }
            .avoidingWindowControls()
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func controls(_ runner: GameRunner, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 12) {
            if !runner.buttons.isEmpty {
                let layout = alignment == .center
                    ? AnyLayout(HStackLayout(spacing: 12))
                    : AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                layout {
                    ForEach(runner.buttons) { button in
                        Button {
                            runner.send(.button(button.id))
                        } label: {
                            PixelText(button.label, scale: 2)
                        }
                        .buttonStyle(PixelButtonStyle(isOn: button.isOn))
                        .accessibilityLabel(button.label)
                        .accessibilityAddTraits(button.isOn ? .isSelected : [])
                    }
                }
            }
            Text(entry.info.controls)
                .font(.footnote.monospaced())
                .multilineTextAlignment(alignment == .center ? .center : .leading)
                .opacity(0.7)
                .padding(.horizontal, alignment == .center ? 24 : 0)
                .fixedSize(horizontal: false, vertical: true)
        }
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
