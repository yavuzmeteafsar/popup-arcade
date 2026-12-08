import SwiftUI

@main
struct PopupArcadeApp: App {
    @State private var store = ScoreStore()

    var body: some Scene {
        WindowGroup {
            MenuView()
                .environment(store)
        }
    }
}
