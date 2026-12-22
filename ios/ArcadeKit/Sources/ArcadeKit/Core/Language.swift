import Foundation

public enum Language: String, Sendable, CaseIterable {
    case en
    case tr

    public static func preferred(from identifiers: [String]) -> Language {
        guard let first = identifiers.first?.lowercased() else { return .en }
        return first == "tr" || first.hasPrefix("tr-") || first.hasPrefix("tr_") ? .tr : .en
    }

    public func pixelCase(_ text: String) -> String {
        switch self {
        case .en: return text
        case .tr: return text.replacingOccurrences(of: "i", with: "\u{0130}")
        }
    }
}
