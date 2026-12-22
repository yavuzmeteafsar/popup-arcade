import Foundation

public struct Phrase: Sendable, Equatable {
    public let en: String
    public let tr: String

    public init(_ en: String, _ tr: String) {
        self.en = en
        self.tr = tr
    }

    public func text(_ language: Language) -> String {
        switch language {
        case .en: return en
        case .tr: return tr
        }
    }
}

public struct GameHint: Sendable, Identifiable, Equatable {
    public let icon: String
    public let label: Phrase
    public let detail: Phrase
    public let cardOnly: Bool

    public var id: String { icon }

    public init(_ icon: String, label: Phrase, detail: Phrase, cardOnly: Bool = false) {
        self.icon = icon
        self.label = label
        self.detail = detail
        self.cardOnly = cardOnly
    }
}

public struct GameGuide: Sendable, Equatable {
    public let goal: Phrase
    public let hints: [GameHint]
    public let credit: Phrase?

    public init(goal: Phrase, hints: [GameHint], credit: Phrase? = nil) {
        self.goal = goal
        self.hints = hints
        self.credit = credit
    }

    public var pinnedHints: [GameHint] {
        hints.filter { !$0.cardOnly }
    }
}
