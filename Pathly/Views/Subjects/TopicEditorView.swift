import SwiftUI
import SwiftData

struct TopicEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let subject: Subject
    let topic: Topic?

    @Query(sort: [SortDescriptor(\StudyGoal.targetDate)]) private var goals: [StudyGoal]

    @State private var name: String
    @State private var estimatedMinutes: Int
    @State private var weaknessLevel: Int
    @State private var importanceWeight: Double
    @State private var selectedGoalID: UUID?
    @State private var isShowingAdvancedSettings: Bool
    @State private var errorMessage: String?

    private let planningEngine = PlanningEngine()

    init(subject: Subject, topic: Topic? = nil) {
        self.subject = subject
        self.topic = topic
        _name = State(initialValue: topic?.name ?? "")
        _estimatedMinutes = State(initialValue: max(topic?.estimatedMinutesTotal ?? 120, 30))
        _weaknessLevel = State(initialValue: topic?.clampedWeakness ?? 3)
        _importanceWeight = State(initialValue: topic?.importanceWeight ?? 1.0)
        _selectedGoalID = State(initialValue: topic?.goal?.id)
        _isShowingAdvancedSettings = State(initialValue: topic != nil)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Topic") {
                    TextField("Name", text: $name)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("How big is this topic?")
                            .font(.subheadline.weight(.semibold))

                        HStack(spacing: 10) {
                            workloadButton(title: "Quick", minutes: 45)
                            workloadButton(title: "Standard", minutes: 90)
                            workloadButton(title: "Deep", minutes: 150)
                        }

                        Text("Current estimate: \(estimatedMinutes) min")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Goal") {
                    Picker("Target goal", selection: $selectedGoalID) {
                        Text("None").tag(UUID?.none)
                        ForEach(goals) { goal in
                            Text(goal.title).tag(UUID?.some(goal.id))
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section {
                    DisclosureGroup("Fine-tune planning", isExpanded: $isShowingAdvancedSettings) {
                        Stepper("Custom estimate: \(estimatedMinutes) min", value: $estimatedMinutes, in: 30...1200, step: 15)
                        Stepper("Weakness level: \(weaknessLevel)", value: $weaknessLevel, in: 1...5)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Importance weight: \(importanceWeight, format: .number.precision(.fractionLength(1)))x")
                            Slider(value: $importanceWeight, in: 0.5...2.0, step: 0.1)
                        }
                        .padding(.top, 4)
                    }
                }
            }
            .navigationTitle(topic == nil ? Text("New Topic") : Text("Edit Topic"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: saveTopic)
                        .fontWeight(.semibold)
                }
            }
            .alert("Unable to Save Topic", isPresented: .constant(errorMessage != nil), actions: {
                Button("OK", role: .cancel) {
                    errorMessage = nil
                }
            }, message: {
                Text(errorMessage ?? "")
            })
        }
    }

    private func saveTopic() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorMessage = PathlyL10n.string(
                "error.topic.name_required",
                fallback: "Each topic needs a name before it can be planned."
            )
            return
        }

        let goal = goals.first { $0.id == selectedGoalID }

        do {
            if let topic {
                topic.name = trimmedName
                topic.estimatedMinutesTotal = estimatedMinutes
                topic.weaknessLevel = weaknessLevel
                topic.importanceWeight = importanceWeight
                topic.goal = goal
                topic.completedMinutes = min(topic.completedMinutes, topic.estimatedMinutesTotal)
            } else {
                modelContext.insert(
                    Topic(
                        subject: subject,
                        goal: goal,
                        name: trimmedName,
                        estimatedMinutesTotal: estimatedMinutes,
                        weaknessLevel: weaknessLevel,
                        importanceWeight: importanceWeight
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

    private func workloadButton(title: LocalizedStringKey, minutes: Int) -> some View {
        Button {
            estimatedMinutes = minutes
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .tint(estimatedMinutes == minutes ? PathlyTheme.accent : PathlyTheme.accentSoft)
        .foregroundStyle(estimatedMinutes == minutes ? .white : PathlyTheme.ink)
    }
}
