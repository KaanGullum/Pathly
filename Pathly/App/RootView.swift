import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(PathlyAppState.self) private var appState
    @AppStorage("pathly.completedOnboarding") private var hasCompletedOnboarding = false

    @Query(sort: [SortDescriptor(\UserProfile.createdAt)]) private var profiles: [UserProfile]
    @Query(sort: [SortDescriptor(\Subject.createdAt)]) private var subjects: [Subject]
    @Query(sort: [SortDescriptor(\Topic.createdAt)]) private var topics: [Topic]

    private var shouldShowOnboarding: Bool {
        appState.forceOnboarding || !hasCompletedOnboarding || profiles.isEmpty || subjects.isEmpty || topics.isEmpty
    }

    var body: some View {
        Group {
            if shouldShowOnboarding {
                OnboardingFlowView {
                    hasCompletedOnboarding = true
                    appState.forceOnboarding = false
                }
            } else {
                PathlyTabView()
            }
        }
        .animation(.snappy, value: shouldShowOnboarding)
    }
}
