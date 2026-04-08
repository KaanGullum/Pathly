import SwiftUI

struct PathlyTabView: View {
    @Environment(PathlyAppState.self) private var appState

    var body: some View {
        @Bindable var appState = appState

        TabView(selection: $appState.selectedTab) {
            TodayDashboardView()
                .tabItem {
                    Label("Today", systemImage: "sun.max.fill")
                }
                .tag(0)

            SubjectsLibraryView()
                .tabItem {
                    Label("Subjects", systemImage: "books.vertical.fill")
                }
                .tag(1)

            AnalyticsDashboardView()
                .tabItem {
                    Label("Analytics", systemImage: "chart.bar.xaxis")
                }
                .tag(2)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .tag(3)
        }
        .tint(PathlyTheme.accent)
    }
}
