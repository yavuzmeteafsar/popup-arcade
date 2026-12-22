import SwiftUI

@main
struct PopupArcadeApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var booted = false
    @State private var store = ScoreStore()
    @State private var settings = AppSettings()

    var body: some Scene {
        WindowGroup {
            MenuView()
                .environment(store)
                .environment(settings)
                .onAppear { settings.applyTheme() }
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                settings.refreshSystemLanguage()
                SoundPlayer.shared.resume()
                if !booted {
                    booted = true
                    SoundPlayer.shared.play(.boot, after: 0.25)
                }
            case .background:
                SoundPlayer.shared.pause()
            default:
                break
            }
        }
    }
}
