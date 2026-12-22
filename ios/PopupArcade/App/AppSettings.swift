import UIKit
import Observation
import ArcadeKit

enum AppTheme: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case en
    case tr

    var id: String { rawValue }
}

@MainActor
@Observable
final class AppSettings {
    static let languageKey = "language"
    static let themeKey = "theme"
    static let seenGuidesKey = "seenGuides"

    @ObservationIgnored private let defaults: UserDefaults

    var language: AppLanguage {
        didSet { defaults.set(language.rawValue, forKey: Self.languageKey) }
    }

    var theme: AppTheme {
        didSet {
            defaults.set(theme.rawValue, forKey: Self.themeKey)
            applyTheme()
        }
    }

    var sound: Bool {
        didSet {
            defaults.set(sound, forKey: SoundPlayer.settingKey)
            SoundPlayer.shared.settingChanged()
        }
    }

    var haptics: Bool {
        didSet { defaults.set(haptics, forKey: Haptics.settingKey) }
    }

    private(set) var seenGuides: Set<String>
    private(set) var systemLanguage = Language.preferred(from: Locale.preferredLanguages)

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        language = AppLanguage(rawValue: defaults.string(forKey: Self.languageKey) ?? "") ?? .system
        theme = AppTheme(rawValue: defaults.string(forKey: Self.themeKey) ?? "") ?? .system
        sound = defaults.object(forKey: SoundPlayer.settingKey) as? Bool ?? true
        haptics = defaults.object(forKey: Haptics.settingKey) as? Bool ?? true
        seenGuides = Set(defaults.stringArray(forKey: Self.seenGuidesKey) ?? [])
    }

    func markGuideSeen(_ id: String) {
        guard seenGuides.insert(id).inserted else { return }
        defaults.set(seenGuides.sorted(), forKey: Self.seenGuidesKey)
    }

    var strings: Strings {
        switch language {
        case .system: return Strings(language: systemLanguage)
        case .en: return Strings(language: .en)
        case .tr: return Strings(language: .tr)
        }
    }

    func refreshSystemLanguage() {
        let current = Language.preferred(from: Locale.preferredLanguages)
        if current != systemLanguage { systemLanguage = current }
    }

    func applyTheme() {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.overrideUserInterfaceStyle = theme.interfaceStyle
            }
        }
    }
}
