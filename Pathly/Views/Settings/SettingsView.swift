import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue

    @State private var errorMessage: String?
    @State private var isShowingResetConfirmation = false

    private let sampleDataSeeder = SampleDataSeeder()

    var body: some View {
        NavigationStack {
            PathlyScreen {
                ScrollView {
                    VStack(spacing: 16) {
                        DashboardCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Language")
                                    .font(.headline)
                                    .foregroundStyle(PathlyTheme.ink)

                                Text("Choose the language Pathly should use across the app.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)

                                Picker("App language", selection: $appLanguageRawValue) {
                                    ForEach(AppLanguage.allCases) { language in
                                        Text(language.displayName).tag(language.rawValue)
                                    }
                                }
                                .pickerStyle(.segmented)
                            }
                        }

                        DashboardCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Data & privacy")
                                    .font(.headline)
                                    .foregroundStyle(PathlyTheme.ink)

                                Text("Pathly keeps your study data on this device. Reset only if you want a completely fresh start.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)

                                Button(role: .destructive) {
                                    isShowingResetConfirmation = true
                                } label: {
                                    Text("Reset all local data")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.red)
                            }
                        }

                        Text("v\(Bundle.main.pathlyVersionString) (\(Bundle.main.pathlyBuildString))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 18)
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

    private func clearAllAndRestart() {
        do {
            try sampleDataSeeder.clearAll(in: modelContext)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
