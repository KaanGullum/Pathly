import SwiftUI
import SwiftData

@main
struct PathlyApp: App {
    @State private var appState = PathlyAppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .modelContainer(PathlyPersistence.sharedModelContainer)
        }
    }
}
