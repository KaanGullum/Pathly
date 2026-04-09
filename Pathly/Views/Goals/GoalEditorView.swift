import SwiftUI
import SwiftData

struct GoalEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let goal: StudyGoal?

    @State private var title: String
    @State private var targetDate: Date
    @State private var notes: String
    @State private var errorMessage: String?

    private let planningEngine = PlanningEngine()

    init(goal: StudyGoal? = nil) {
        self.goal = goal
        _title = State(initialValue: goal?.title ?? "")
        _targetDate = State(initialValue: goal?.targetDate ?? Calendar.current.date(byAdding: .day, value: 14, to: .now) ?? .now)
        _notes = State(initialValue: goal?.notes ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Goal details") {
                    TextField("Exam title", text: $title)
                    DatePicker("Target date", selection: $targetDate, displayedComponents: .date)
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...5)
                }
            }
            .navigationTitle(goal == nil ? Text("New Goal") : Text("Edit Goal"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: saveGoal)
                        .fontWeight(.semibold)
                }
            }
            .alert("Unable to Save Goal", isPresented: .constant(errorMessage != nil), actions: {
                Button("OK", role: .cancel) {
                    errorMessage = nil
                }
            }, message: {
                Text(errorMessage ?? "")
            })
        }
    }

    private func saveGoal() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            errorMessage = PathlyL10n.string(
                "error.goal.title_required",
                fallback: "Give this goal a title so it can drive urgency correctly."
            )
            return
        }

        do {
            if let goal {
                goal.title = trimmedTitle
                goal.targetDate = targetDate
                goal.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : notes
            } else {
                modelContext.insert(
                    StudyGoal(
                        title: trimmedTitle,
                        targetDate: targetDate,
                        notes: notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : notes
                    )
                )
            }

            try modelContext.save()
            _ = try planningEngine.regeneratePlan(in: modelContext)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
