import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(PathlyAppState.self) private var appState
    @AppStorage("pathly.completedOnboarding") private var hasCompletedOnboarding = false

    @State private var errorMessage: String?
    @State private var isShowingResetConfirmation = false

    private let planningEngine = PlanningEngine()
    private let sampleDataSeeder = SampleDataSeeder()

    var body: some View {
        NavigationStack {
            Form {
                Section("Planning") {
                    Button("Generate fresh 7-day plan") {
                        generateFreshPlan()
                    }

                    Button("Re-run onboarding") {
                        appState.forceOnboarding = true
                        hasCompletedOnboarding = false
                    }
                }

                Section("Demo") {
                    Button("Load demo scenario") {
                        loadDemo()
                    }

                    Button("Clear all data and restart", role: .destructive) {
                        isShowingResetConfirmation = true
                    }
                }

                Section("App info") {
                    Text("Pathly is an offline-first study planner that uses a deterministic priority engine to decide what to study next.")
                    Text("Version 1.0 MVP")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .alert("Reset Pathly?", isPresented: $isShowingResetConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button("Reset", role: .destructive) {
                    clearAllAndRestart()
                }
            } message: {
                Text("This deletes all local data and takes you back through onboarding.")
            }
            .alert("Unable to Finish Action", isPresented: .constant(errorMessage != nil), actions: {
                Button("OK", role: .cancel) {
                    errorMessage = nil
                }
            }, message: {
                Text(errorMessage ?? "")
            })
        }
    }

    private func generateFreshPlan() {
        do {
            _ = try planningEngine.regeneratePlan(in: modelContext)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func loadDemo() {
        do {
            try sampleDataSeeder.seedDemo(in: modelContext, replaceExisting: true, regeneratePlan: true)
            hasCompletedOnboarding = true
            appState.forceOnboarding = false
            appState.selectedTab = 0
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func clearAllAndRestart() {
        do {
            try sampleDataSeeder.clearAll(in: modelContext)
            hasCompletedOnboarding = false
            appState.forceOnboarding = true
            appState.selectedTab = 0
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
