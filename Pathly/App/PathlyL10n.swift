import Foundation

enum PathlyL10n {
    static var currentLanguage: AppLanguage {
        guard
            let rawValue = UserDefaults.standard.string(forKey: AppLanguage.storageKey),
            let language = AppLanguage(rawValue: rawValue)
        else {
            return .system
        }

        return language
    }

    static func string(_ key: String, fallback: String) -> String {
        if currentLanguage == .english {
            return fallback
        }

        let bundle = bundle(for: currentLanguage)
        let localized = bundle.localizedString(forKey: key, value: fallback, table: nil)
        return localized.isEmpty ? fallback : localized
    }

    static func format(_ key: String, fallback: String, _ arguments: CVarArg...) -> String {
        String(format: string(key, fallback: fallback), locale: currentLanguage.locale, arguments: arguments)
    }

    static func abbreviatedDate(_ date: Date) -> String {
        date.formatted(
            Date.FormatStyle(date: .abbreviated, time: .omitted)
                .locale(currentLanguage.locale)
        )
    }

    private static func bundle(for language: AppLanguage) -> Bundle {
        guard
            let code = language.localizationCode,
            let path = Bundle.main.path(forResource: code, ofType: "lproj"),
            let bundle = Bundle(path: path)
        else {
            return .main
        }

        return bundle
    }
}

extension Bundle {
    var pathlyVersionString: String {
        object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    var pathlyBuildString: String {
        object(forInfoDictionaryKey: kCFBundleVersionKey as String) as? String ?? "1"
    }
}
