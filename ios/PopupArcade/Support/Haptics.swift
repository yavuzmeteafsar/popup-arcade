import UIKit
import ArcadeKit

final class Haptics {
    static let settingKey = "haptics"

    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let notification = UINotificationFeedbackGenerator()
    private let selection = UISelectionFeedbackGenerator()

    private var enabled: Bool {
        UserDefaults.standard.object(forKey: Self.settingKey) as? Bool ?? true
    }

    func prepare() {
        guard enabled else { return }
        light.prepare()
        selection.prepare()
    }

    func play(_ items: [Feedback]) {
        guard enabled, let item = items.max(by: { Self.weight($0) < Self.weight($1) }) else { return }
        switch item {
        case .tap: light.impactOccurred()
        case .bump: medium.impactOccurred()
        case .impact: rigid.impactOccurred()
        case .success: notification.notificationOccurred(.success)
        case .failure: notification.notificationOccurred(.error)
        case .selection: selection.selectionChanged()
        }
    }

    private static func weight(_ feedback: Feedback) -> Int {
        switch feedback {
        case .selection: return 0
        case .tap: return 1
        case .bump: return 2
        case .impact: return 3
        case .success: return 4
        case .failure: return 5
        }
    }
}
