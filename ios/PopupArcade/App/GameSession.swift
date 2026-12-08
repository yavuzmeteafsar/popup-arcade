import Foundation
import Observation
import ArcadeKit

@Observable
final class GameSession: ScoreSink {
    let info: GameInfo
    private let store: ScoreStore
    private(set) var mode: String?
    private(set) var score = 0
    private(set) var high: Int?

    init(info: GameInfo, store: ScoreStore) {
        self.info = info
        self.store = store
        high = store.best(info.id)
    }

    private var key: String {
        mode.map { "\(info.id):\($0)" } ?? info.id
    }

    func setMode(_ mode: String?) {
        self.mode = mode
        high = store.best(key)
    }

    func getHigh() -> Int? {
        store.best(key)
    }

    func setScore(_ value: Int) {
        if score != value { score = value }
    }

    @discardableResult
    func submit(_ value: Int) -> Bool {
        guard info.isBetter(value, than: store.best(key)) else { return false }
        store.update(key, to: value)
        high = value
        return true
    }

    func flush() {
        store.save()
    }
}
