import ArcadeKit

struct Strings {
    let language: Language

    private func pick(_ en: String, _ tr: String) -> String {
        language == .tr ? tr : en
    }

    var settings: String { pick("Settings", "Ayarlar") }
    var done: String { pick("Done", "Bitti") }
    var score: String { pick("Score", "Skor") }
    var best: String { pick("Best", "Rekor") }
    var noRecord: String { pick("No record yet", "Henüz rekor yok") }
    var backToGames: String { pick("Back to games", "Oyunlara dön") }
    var howToPlay: String { pick("How to play", "Nasıl oynanır") }
    var gotIt: String { pick("Got it", "Tamam") }
    var languageTitle: String { pick("Language", "Dil") }
    var systemLanguage: String { pick("System", "Sistem") }
    var theme: String { pick("Theme", "Tema") }
    var sound: String { pick("Sound", "Ses") }
    var on: String { pick("On", "Açık") }
    var off: String { pick("Off", "Kapalı") }
    var haptics: String { pick("Haptics", "Titreşim") }
    var links: String { pick("Links", "Bağlantılar") }
    var privacyPolicy: String { pick("Privacy policy", "Gizlilik politikası") }
    var support: String { pick("Support", "Destek") }
    var about: String { pick("About", "Hakkında") }
    var version: String { pick("Version", "Sürüm") }

    func gameArea(_ name: String) -> String { pick("\(name) game", "\(name) oyunu") }

    func themeName(_ theme: AppTheme) -> String {
        switch theme {
        case .system: return pick("System", "Sistem")
        case .light: return pick("Light", "Açık")
        case .dark: return pick("Dark", "Koyu")
        }
    }

    var license: String {
        pick(
            "© 2026 Yavuz Mete Afşar. All rights reserved. Noughtline's game logic is based on MIT-licensed work by Irmak Önder.",
            "© 2026 Yavuz Mete Afşar. Tüm hakları saklıdır. Noughtline'ın oyun mantığı, Irmak Önder'in MIT lisanslı çalışmasına dayanır."
        )
    }

    var privacyNote: String {
        pick(
            "No accounts, no ads, no tracking. High scores stay on this device.",
            "Hesap yok, reklam yok, takip yok. Rekorlar bu cihazda kalır."
        )
    }
}
