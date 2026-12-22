import Foundation

public struct GameText: Sendable {
    public let language: Language

    public init(_ language: Language) {
        self.language = language
    }

    private func pick(_ en: String, _ tr: String) -> String {
        language == .tr ? tr : en
    }

    private func pixel(_ en: String, _ tr: String) -> String {
        language.pixelCase(pick(en, tr))
    }

    var tapToStart: String { pixel("Tap to start", "Başlamak için dokun") }
    var tapToResume: String { pixel("Tap to resume", "Devam için dokun") }
    var tapToRestart: String { pixel("Tap to restart", "Tekrar için dokun") }
    var tapToRetry: String { pixel("Tap to retry", "Tekrar dokun") }
    var tapForNextRound: String { pixel("Tap for next round", "Sonraki tur için dokun") }
    var tapToPlayAgain: String { pixel("Tap to play again", "Tekrar için dokun") }
    var paused: String { pixel("Paused", "Duraklatıldı") }
    var gameOver: String { pixel("Game over", "Oyun bitti") }
    var crash: String { pixel("Crash", "Çarptın") }
    var newHighScore: String { pixel("New high score!", "Yeni rekor!") }
    var newBest: String { pixel("New best!", "Yeni rekor!") }
    var cleared: String { pixel("Cleared!", "Temizlendi!") }
    var hold: String { pixel("Hold", "Sakla") }
    var next: String { pixel("Next", "Sıradaki") }
    var level: String { pixel("Level", "Seviye") }
    var lines: String { pixel("Lines", "Satır") }
    var you: String { pixel("You", "Sen") }
    var lives: String { pixel("Lives", "Can") }
    var streak: String { pixel("Streak", "Seri") }
    var streakOver: String { pixel("Streak over", "Seri bitti") }
    var round: String { pixel("Round", "Tur") }
    var draws: String { pixel("Draws", "Berabere") }
    var draw: String { pixel("Draw", "Berabere") }
    var youWin: String { pixel("You win", "Kazandın") }
    var cpuWins: String { pixel("CPU wins", "CPU kazandı") }
    var yourTurn: String { pixel("Your turn", "Sıra sende") }
    var winPoints: String { pixel("win", "galip") }
    var drawPoints: String { pixel("draw", "eşit") }
    var twoPlayers: String { pixel("2P", "2K") }

    var holdButton: String { pick("Hold", "Sakla") }
    var pauseButton: String { pick("Pause", "Durdur") }
    var resumeButton: String { pick("Resume", "Devam") }
    var flagModeButton: String { pick("Flag mode", "Bayrak modu") }

    func wins(_ mark: String) -> String { pixel("\(mark) wins", "\(mark) kazandı") }
    func toPlay(_ mark: String) -> String { pixel("\(mark) to play", "Sıra: \(mark)") }

    var messageTitles: [String] { [paused, gameOver, crash, draw, youWin, cpuWins, wins("X")] }
    var messageLines: [String] {
        [tapToStart, tapToResume, tapToRestart, tapForNextRound, tapToPlayAgain, newHighScore]
    }
}

public enum ModeNames {
    public static let easy = Phrase("Easy", "Kolay")
    public static let normal = Phrase("Normal", "Normal")
    public static let hard = Phrase("Hard", "Zor")
}
