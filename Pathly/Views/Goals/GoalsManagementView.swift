import SwiftUI
import SwiftData

struct GoalsManagementView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\StudyGoal.targetDate)]) private var goals: [StudyGoal]

    @State private var editingGoal: StudyGoal?
    @State private var isPresentingEditor = false

    private let planningEngine = PlanningEngine()

    var body: some View {
        List {
            if goals.isEmpty {
                Section {
                    EmptyStateView(
                        systemImage: "target",
                        title: "No goals yet",
                        message: "Add your first exam or target date so Pathly can raise urgency as deadlines get closer."
                    )
                    .listRowBackground(Color.clear)
                }
            } else {
                Section("Upcoming goals") {
                    ForEach(goals) { goal in
                        Button {
                            editingGoal = goal
                            isPresentingEditor = true
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(goal.title)
                                    .font(.headline)
                                    .foregroundStyle(PathlyTheme.ink)

                                Text(goal.targetDate, format: Date.FormatStyle(date: .abbreviated, time: .omitted))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)

                                if let notes = goal.notes, !notes.isEmpty {
                                    Text(notes)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onDelete(perform: deleteGoals)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.clear)
        .navigationTitle("Goals")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editingGoal = nil
                    isPresentingEditor = true
                } label: {
                    Label("Add Goal", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isPresentingEditor) {
            GoalEditorView(goal: editingGoal)
        }
    }

    private func deleteGoals(at offsets: IndexSet) {
        do {
            for index in offsets {
                modelContext.delete(goals[index])
            }
            try modelContext.save()
            _ = try planningEngine.regeneratePlan(in: modelContext)
        } catch {
            assertionFailure("Failed to delete goals: \(error)")
        }
    }
}
