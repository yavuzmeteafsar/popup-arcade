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

    var body: some View {
        let palette = Palette.current(scheme)
        VStack(spacing: 0) {
            header
            if let session {
                ScoreBar(info: entry.info, session: session)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
            }
            if let runner {
                GameCanvasView(runner: runner, title: entry.info.name)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                controls(runner)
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
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func controls(_ runner: GameRunner) -> some View {
        VStack(spacing: 12) {
            if !runner.buttons.isEmpty {
                HStack(spacing: 12) {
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
                .multilineTextAlignment(.center)
                .opacity(0.7)
                .padding(.horizontal, 24)
        }
        .padding(.bottom, 12)
    }
}

private struct ScoreBar: View {
    let info: GameInfo
    let session: GameSession

    var body: some View {
        HStack {
            stat("Score", info.format(session.score))
            Spacer()
            stat("Best", session.high.map(info.format) ?? "—")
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
