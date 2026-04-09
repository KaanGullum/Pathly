import SwiftUI
import SwiftData

struct QuickTopicCaptureView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let subject: Subject

    @Query(sort: [SortDescriptor(\StudyGoal.targetDate)]) private var goals: [StudyGoal]

    @State private var topicInput = ""
    @State private var defaultMinutes = 90
    @State private var selectedGoalID: UUID?
    @State private var errorMessage: String?

    private let quickCaptureService = TopicQuickCaptureService()
    private let planningEngine = PlanningEngine()

    var body: some View {
        NavigationStack {
            Form {
                Section("Paste topics") {
                    Text("Drop in one topic per line. Optional minute hints like `Integrals | 120` also work.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    TextField(
                        "Limits\nDerivatives\nIntegrals | 120\nProbability",
                        text: $topicInput,
                        axis: .vertical
                    )
                    .lineLimit(8...12)
                }

                Section("Defaults") {
                    Picker("Default workload", selection: $defaultMinutes) {
                        Text("45m").tag(45)
                        Text("90m").tag(90)
                        Text("150m").tag(150)
                    }
                    .pickerStyle(.segmented)

                    Picker("Goal", selection: $selectedGoalID) {
                        Text("None").tag(UUID?.none)
                        ForEach(goals) { goal in
                            Text(goal.title).tag(UUID?.some(goal.id))
                        }
                    }
                    .pickerStyle(.menu)
                }
            }
            .navigationTitle("Quick Add Topics")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Add", action: saveTopics)
                        .fontWeight(.semibold)
                        .disabled(topicInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .alert("Unable to Add Topics", isPresented: .constant(errorMessage != nil), actions: {
                Button("OK", role: .cancel) {
                    errorMessage = nil
                }
            }, message: {
                Text(errorMessage ?? "")
            })
        }
    }

    private func saveTopics() {
        let goal = goals.first { $0.id == selectedGoalID }

        do {
            let result = try quickCaptureService.createTopics(
                topicInput: topicInput,
                for: subject,
                goal: goal,
                defaultMinutes: defaultMinutes,
                in: modelContext
            )

            guard result.createdCount > 0 else {
                errorMessage = PathlyL10n.format(
                    "error.quick_capture.duplicate_topics",
                    fallback: "Those topics are already in %@.",
                    subject.name
                )
                return
            }

            try modelContext.save()
            _ = try planningEngine.regeneratePlan(in: modelContext)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
