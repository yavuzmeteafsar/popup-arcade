import Foundation
import Observation
import ArcadeKit

@Observable
final class ScoreStore {
    private static let key = "highScores"

    private let defaults: UserDefaults
    private(set) var highs: [String: Int]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        highs = defaults.dictionary(forKey: Self.key) as? [String: Int] ?? [:]
    }

    func best(_ key: String) -> Int? {
        highs[key]
    }

    func update(_ key: String, to value: Int) {
        highs[key] = value
    }

    func save() {
        defaults.set(highs, forKey: Self.key)
    }

    func bestLabel(for info: GameInfo) -> String {
        if info.modes.isEmpty {
            guard let best = highs[info.id] else { return "No record yet" }
            return "Best \(info.format(best))"
        }
        let parts = info.modes.map { mode in (mode.label, highs["\(info.id):\(mode.id)"]) }
        if parts.allSatisfy({ $0.1 == nil }) { return "No record yet" }
        return parts.map { label, value in "\(label) \(value.map(info.format) ?? "—")" }.joined(separator: " · ")
    }
}
