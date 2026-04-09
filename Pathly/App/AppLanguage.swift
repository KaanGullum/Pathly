import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case english
    case turkish

    static let storageKey = "pathly.appLanguage"

    var id: String { rawValue }

    var locale: Locale {
        switch self {
        case .system:
            return .autoupdatingCurrent
        case .english:
            return Locale(identifier: "en")
        case .turkish:
            return Locale(identifier: "tr")
        }
    }

    var localizationCode: String? {
        switch self {
        case .system:
            return nil
        case .english:
            return "en"
        case .turkish:
            return "tr"
        }
    }

    var displayName: String {
        switch self {
        case .system:
            return PathlyL10n.string("language.system", fallback: "System")
        case .english:
            return PathlyL10n.string("language.english", fallback: "English")
        case .turkish:
            return PathlyL10n.string("language.turkish", fallback: "Türkçe")
        }
    }
}
