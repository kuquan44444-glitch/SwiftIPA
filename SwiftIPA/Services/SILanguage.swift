import Foundation

enum SILanguage: String, CaseIterable, Identifiable {
    static let preferenceKey = "SwiftIPA.preferredLanguage"

    case system, vietnamese = "vi", english = "en"
    var id: String { rawValue }

    static var selected: Self {
        Self(rawValue: UserDefaults.standard.string(forKey: preferenceKey) ?? "") ?? .system
    }

    var overrideLocale: Locale? {
        self == .system ? nil : Locale(identifier: rawValue)
    }

    static func text(_ key: String.LocalizationValue) -> String {
        let choice = selected
        guard let locale = choice.overrideLocale else { return String(localized: key) }
        let path = Bundle.main.path(forResource: choice.rawValue, ofType: "lproj")
        let bundle = path.flatMap { Bundle(path: $0) } ?? .main
        return String(localized: key, bundle: bundle, locale: locale)
    }
}
