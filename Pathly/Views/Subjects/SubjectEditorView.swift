import SwiftUI
import SwiftData

struct SubjectEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let subject: Subject?

    @State private var name: String
    @State private var selectedColor: String
    @State private var errorMessage: String?

    init(subject: Subject? = nil) {
        self.subject = subject
        _name = State(initialValue: subject?.name ?? "")
        _selectedColor = State(initialValue: subject?.colorName ?? PathlyTheme.subjectPalette.first ?? "Lagoon")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Subject") {
                    TextField("Name", text: $name)

                    Picker("Color", selection: $selectedColor) {
                        ForEach(PathlyTheme.subjectPalette, id: \.self) { colorName in
                            HStack {
                                Circle()
                                    .fill(PathlyTheme.subjectColor(named: colorName))
                                    .frame(width: 14, height: 14)
                                Text(colorName)
                            }
                            .tag(colorName)
                        }
                    }
                }
            }
            .navigationTitle(subject == nil ? Text("New Subject") : Text("Edit Subject"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: saveSubject)
                        .fontWeight(.semibold)
                }
            }
            .alert("Unable to Save Subject", isPresented: .constant(errorMessage != nil), actions: {
                Button("OK", role: .cancel) {
                    errorMessage = nil
                }
            }, message: {
                Text(errorMessage ?? "")
            })
        }
    }

    private func saveSubject() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorMessage = PathlyL10n.string(
                "error.subject.name_required",
                fallback: "Give this subject a name so you can track its topics clearly."
            )
            return
        }

        do {
            if let subject {
                subject.name = trimmedName
                subject.colorName = selectedColor
            } else {
                modelContext.insert(Subject(name: trimmedName, colorName: selectedColor))
            }

            try modelContext.save()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
