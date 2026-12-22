import SwiftUI
import ArcadeKit

struct SettingsView: View {
    static let privacyPolicyURL = URL(string: "https://yavuzmeteafsar.github.io/popup-arcade/privacy.html")!
    static let supportURL = URL(string: "https://github.com/yavuzmeteafsar/popup-arcade/issues")!

    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    init() {}

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    var body: some View {
        @Bindable var settings = settings
        let t = settings.strings
        NavigationStack {
            Form {
                Section(t.theme) {
                    Picker(t.theme, selection: $settings.theme) {
                        ForEach(AppTheme.allCases) { theme in
                            Text(t.themeName(theme)).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                Section {
                    Picker(t.languageTitle, selection: $settings.language) {
                        Text(t.systemLanguage).tag(AppLanguage.system)
                        Text(verbatim: "English").tag(AppLanguage.en)
                        Text(verbatim: "Türkçe").tag(AppLanguage.tr)
                    }
                    Toggle(t.sound, isOn: $settings.sound)
                    Toggle(t.haptics, isOn: $settings.haptics)
                }
                Section(t.links) {
                    Link(t.privacyPolicy, destination: Self.privacyPolicyURL)
                    Link(t.support, destination: Self.supportURL)
                }
                Section {
                    LabeledContent(t.version, value: version)
                    Text(t.license)
                        .font(.footnote)
                } header: {
                    Text(t.about)
                } footer: {
                    Text(t.privacyNote)
                }
            }
            .navigationTitle(t.settings)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(t.done) { dismiss() }
                }
            }
        }
    }
}
