import SwiftUI
import SwiftData

@main
struct PathlyApp: App {
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @State private var appState = PathlyAppState()

    private var currentLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRawValue) ?? .system
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .environment(\.locale, currentLanguage.locale)
                .modelContainer(PathlyPersistence.sharedModelContainer)
        }
    }
}
