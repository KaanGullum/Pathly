import SwiftUI
import SwiftData

struct AvailabilityBlockEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let block: AvailabilityBlock?

    @State private var weekday: Weekday
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var useOverride: Bool
    @State private var maxOverride: Int
    @State private var errorMessage: String?

    private let planningEngine = PlanningEngine()
    private let calendar = Calendar.current

    init(block: AvailabilityBlock? = nil) {
        self.block = block

        let baseDate = Calendar.current.startOfDay(for: .now)
        let initialStart = Calendar.current.date(byAdding: .minute, value: ((block?.startHour ?? 18) * 60) + (block?.startMinute ?? 0), to: baseDate) ?? .now
        let initialEnd = Calendar.current.date(byAdding: .minute, value: ((block?.endHour ?? 19) * 60) + (block?.endMinute ?? 30), to: baseDate) ?? .now

        _weekday = State(initialValue: block?.weekday ?? .monday)
        _startTime = State(initialValue: initialStart)
        _endTime = State(initialValue: initialEnd)
        _useOverride = State(initialValue: block?.maxMinutesOverride != nil)
        _maxOverride = State(initialValue: block?.maxMinutesOverride ?? 60)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Availability block") {
                    Picker("Day", selection: $weekday) {
                        ForEach(Weekday.allCases) { weekday in
                            Text(weekday.longName).tag(weekday)
                        }
                    }

                    DatePicker("Start", selection: $startTime, displayedComponents: .hourAndMinute)
                    DatePicker("End", selection: $endTime, displayedComponents: .hourAndMinute)
                }

                Section("Optional cap") {
                    Toggle("Limit minutes in this block", isOn: $useOverride)
                    if useOverride {
                        Stepper("Cap: \(maxOverride) min", value: $maxOverride, in: 15...max(durationMinutes, 15), step: 15)
                    }
                }
            }
            .navigationTitle(block == nil ? Text("New Block") : Text("Edit Block"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: saveBlock)
                        .fontWeight(.semibold)
                }
            }
            .alert("Unable to Save Block", isPresented: .constant(errorMessage != nil), actions: {
                Button("OK", role: .cancel) {
                    errorMessage = nil
                }
            }, message: {
                Text(errorMessage ?? "")
            })
        }
    }

    private var durationMinutes: Int {
        max(Int(endTime.timeIntervalSince(startTime) / 60), 0)
    }

    private func saveBlock() {
        guard endTime > startTime else {
            errorMessage = PathlyL10n.string(
                "error.availability.end_after_start",
                fallback: "Set the end time after the start time so Pathly can calculate daily capacity."
            )
            return
        }

        let startComponents = calendar.dateComponents([.hour, .minute], from: startTime)
        let endComponents = calendar.dateComponents([.hour, .minute], from: endTime)
        let override = useOverride ? min(maxOverride, durationMinutes) : nil

        do {
            if let block {
                block.weekday = weekday
                block.startHour = startComponents.hour ?? 18
                block.startMinute = startComponents.minute ?? 0
                block.endHour = endComponents.hour ?? 19
                block.endMinute = endComponents.minute ?? 30
                block.maxMinutesOverride = override
            } else {
                modelContext.insert(
                    AvailabilityBlock(
                        weekday: weekday,
                        startHour: startComponents.hour ?? 18,
                        startMinute: startComponents.minute ?? 0,
                        endHour: endComponents.hour ?? 19,
                        endMinute: endComponents.minute ?? 30,
                        maxMinutesOverride: override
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
