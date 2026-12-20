import SwiftUI
import Combine

enum SIAppearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
}

final class ThemeManager: ObservableObject {
    static let shared = ThemeManager()

    @Published private(set) var selection: SIThemeID?
    var current: SITheme { selection.map { SITheme.theme(for: $0) } ?? .automatic }
    var colorSchemeOverride: ColorScheme? { selection.map { SITheme.theme(for: $0).colorScheme } }
    var appearance: SIAppearance {
        guard let colorSchemeOverride else { return .system }
        return colorSchemeOverride == .dark ? .dark : .light
    }

    private let defaults = UserDefaults.standard
    private let key = "SwiftIPA.selectedTheme"

    private init() {
        selection = defaults.string(forKey: key).flatMap { SIThemeID(rawValue: $0) }
    }

    func select(_ id: SIThemeID?) {
        if let id {
            defaults.set(id.rawValue, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
        selection = id
    }

    func setAppearance(_ mode: SIAppearance) {
        if mode == appearance { return }
        switch mode {
        case .system: select(nil)
        case .light: select(.orangeLight)
        case .dark: select(.orangeDark)
        }
    }
}
