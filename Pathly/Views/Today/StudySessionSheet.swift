import SwiftUI
import SwiftData

struct StudySessionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let task: StudyTask
    let onSaved: () -> Void

    @State private var actualMinutes: Int
    @State private var difficultyRating = 3
    @State private var focusRating = 3
    @State private var notes = ""
    @State private var isShowingReflectionFields = false
    @State private var errorMessage: String?

    private let taskActionService = StudyTaskActionService()

    init(task: StudyTask, onSaved: @escaping () -> Void = {}) {
        self.task = task
        self.onSaved = onSaved
        _actualMinutes = State(initialValue: max(task.plannedMinutes, 15))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Session") {
                    Text(task.topic.name)
                        .font(.headline)
                    Text(task.topic.subject.name)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("Planned for \(task.plannedMinutes) minutes")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("What happened?") {
                    Stepper("Actual minutes: \(actualMinutes)", value: $actualMinutes, in: 1...max(task.plannedMinutes * 2, 15), step: 5)
                }

                Section {
                    DisclosureGroup("Optional reflections", isExpanded: $isShowingReflectionFields) {
                        Picker("Difficulty", selection: $difficultyRating) {
                            ForEach(1...5, id: \.self) { value in
                                Text("\(value)").tag(value)
                            }
                        }
                        Picker("Focus", selection: $focusRating) {
                            ForEach(1...5, id: \.self) { value in
                                Text("\(value)").tag(value)
                            }
                        }

                        TextField("Notes", text: $notes, axis: .vertical)
                            .lineLimit(3...5)
                    }
                }
            }
            .navigationTitle("Study Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 12) {
                    Button("Need More Time") {
                        savePartial()
                    }
                    .buttonStyle(.bordered)
                    .tint(.orange)

                    Button("Done") {
                        saveComplete()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(PathlyTheme.accent)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(.bar)
            }
            .alert("Unable to Save Session", isPresented: .constant(errorMessage != nil), actions: {
                Button("OK", role: .cancel) {
                    errorMessage = nil
                }
            }, message: {
                Text(errorMessage ?? "")
            })
        }
    }

    private func saveComplete() {
        do {
            try taskActionService.complete(
                task: task,
                actualMinutes: actualMinutes,
                difficultyRating: difficultyRating,
                focusRating: focusRating,
                notes: notes,
                in: modelContext
            )
            onSaved()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func savePartial() {
        do {
            try taskActionService.partial(
                task: task,
                actualMinutes: min(actualMinutes, max(task.plannedMinutes - 1, 1)),
                difficultyRating: difficultyRating,
                focusRating: focusRating,
                notes: notes,
                in: modelContext
            )
            onSaved()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
