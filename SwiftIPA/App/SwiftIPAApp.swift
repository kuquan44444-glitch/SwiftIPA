import SwiftUI

@main
struct SwiftIPAApp: App {
    @ObservedObject private var themeManager = ThemeManager.shared
    @Environment(\.locale) private var systemLocale
    @AppStorage(SILanguage.preferenceKey) private var language = SILanguage.system

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .id(themeManager.selection)
                .preferredColorScheme(themeManager.colorSchemeOverride)
                .environment(\.locale, language.overrideLocale ?? systemLocale)
                .tint(themeManager.current.accent)
        }
    }
}
