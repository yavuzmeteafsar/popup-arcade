import SwiftUI

struct AboutView: View {
    static let privacyPolicyURL = URL(string: "https://yavuzmeteafsar.github.io/popup-arcade/privacy.html")!

    @Environment(\.dismiss) private var dismiss
    @AppStorage(Haptics.settingKey) private var haptics = true

    init() {}

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("Version", value: version)
                    Toggle("Haptics", isOn: $haptics)
                }
                Section("Links") {
                    Link("Privacy policy", destination: Self.privacyPolicyURL)
                    Link("Support", destination: URL(string: "https://github.com/yavuzmeteafsar/popup-arcade/issues")!)
                    Link("Chrome extension", destination: URL(string: "https://chromewebstore.google.com/detail/eoaibbkajcpedainbccbnfngjofhlapk")!)
                }
                Section("License") {
                    Text("© 2026 Yavuz Mete Afşar. All rights reserved. Noughtline's game logic is based on MIT-licensed work by Irmak Önder.")
                        .font(.footnote)
                }
                Section {
                    Text("No accounts, no ads, no tracking. High scores stay on this iPhone.")
                        .font(.footnote)
                }
            }
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
