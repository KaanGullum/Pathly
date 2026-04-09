import SwiftUI
import SwiftData

struct AvailabilityEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(
        sort: [
            SortDescriptor(\AvailabilityBlock.weekdayValue),
            SortDescriptor(\AvailabilityBlock.startHour),
            SortDescriptor(\AvailabilityBlock.startMinute)
        ]
    ) private var blocks: [AvailabilityBlock]

    @State private var editingBlock: AvailabilityBlock?
    @State private var isPresentingEditor = false
    @State private var templateFeedback: String?

    private let planningEngine = PlanningEngine()
    private let templateService = AvailabilityTemplateService()

    var body: some View {
        List {
            Section {
                DashboardCard {
                    AvailabilityPresetPicker { template in
                        apply(template: template)
                    }

                    if let templateFeedback {
                        Text(templateFeedback)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowBackground(Color.clear)
            }

            ForEach(Weekday.allCases) { weekday in
                Section(weekday.longName) {
                    let dayBlocks = blocks.filter { $0.weekday == weekday }
                    if dayBlocks.isEmpty {
                        Text("No study time planned.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(dayBlocks) { block in
                            Button {
                                editingBlock = block
                                isPresentingEditor = true
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(block.timeRangeLabel)
                                        .font(.headline)
                                        .foregroundStyle(PathlyTheme.ink)

                                    Text("\(block.effectiveMinutes) planned minutes")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .onDelete { offsets in
                            delete(dayBlocks, at: offsets)
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .navigationTitle("Availability")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editingBlock = nil
                    isPresentingEditor = true
                } label: {
                    Label("Add Block", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isPresentingEditor) {
            AvailabilityBlockEditorView(block: editingBlock)
        }
    }

    private func delete(_ source: [AvailabilityBlock], at offsets: IndexSet) {
        do {
            for index in offsets {
                modelContext.delete(source[index])
            }
            try modelContext.save()
            _ = try planningEngine.regeneratePlan(in: modelContext)
        } catch {
            assertionFailure("Failed to delete availability block: \(error)")
        }
    }

    private func apply(template: AvailabilityTemplate) {
        do {
            let result = try templateService.apply(template, in: modelContext)
            try modelContext.save()
            _ = try planningEngine.regeneratePlan(in: modelContext)

            if result.insertedCount > 0 {
                let key = result.insertedCount == 1 ? "availability.template.added.singular" : "availability.template.added.plural"
                let fallback = result.insertedCount == 1
                    ? "Added %d block from %@."
                    : "Added %d blocks from %@."
                templateFeedback = PathlyL10n.format(key, fallback: fallback, result.insertedCount, template.title)
            } else {
                templateFeedback = PathlyL10n.format(
                    "availability.template.exists",
                    fallback: "%@ is already in your schedule.",
                    template.title
                )
            }
        } catch {
            assertionFailure("Failed to apply availability template: \(error)")
        }
    }
}
