import SwiftUI
import SwiftData

struct SubjectDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var subject: Subject

    @Query private var topics: [Topic]

    @State private var editingTopic: Topic?
    @State private var isPresentingTopicEditor = false
    @State private var isPresentingSubjectEditor = false
    @State private var isPresentingQuickCapture = false

    private let planningEngine = PlanningEngine()

    init(subject: Subject) {
        let subjectID = subject.id
        self.subject = subject
        _topics = Query(
            filter: #Predicate<Topic> { topic in
                topic.subject.id == subjectID && !topic.archived
            },
            sort: [
                SortDescriptor(\Topic.createdAt),
                SortDescriptor(\Topic.name)
            ]
        )
    }

    var body: some View {
        List {
            Section {
                DashboardCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Circle()
                                .fill(PathlyTheme.subjectColor(named: subject.colorName))
                                .frame(width: 14, height: 14)
                            Text(subject.name)
                                .font(.title3.weight(.semibold))
                        }

                        ProgressView(value: subject.progress)
                            .tint(PathlyTheme.subjectColor(named: subject.colorName))

                        Text("\(subject.totalCompletedMinutes) of \(subject.totalEstimatedMinutes) minutes complete")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowBackground(Color.clear)
            }

            Section {
                DashboardCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Add topics faster", systemImage: "text.badge.plus")
                            .font(.headline)
                            .foregroundStyle(PathlyTheme.ink)

                        Text("Paste a whole outline at once and let Pathly create the topics with sensible defaults.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Button {
                            isPresentingQuickCapture = true
                        } label: {
                            Label("Quick Add Topics", systemImage: "sparkles")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(PathlyTheme.accent)
                    }
                }
                .listRowBackground(Color.clear)
            }

            Section("Topics") {
                if topics.isEmpty {
                    Text("Add a topic to make this subject planable.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(topics) { topic in
                        Button {
                            editingTopic = topic
                            isPresentingTopicEditor = true
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(topic.name)
                                        .font(.headline)
                                        .foregroundStyle(PathlyTheme.ink)
                                    Spacer()
                                    Text("W\(topic.clampedWeakness)")
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(PathlyTheme.accentSoft, in: Capsule())
                                }

                                ProgressView(value: topic.progress)
                                    .tint(PathlyTheme.subjectColor(named: subject.colorName))

                                Text("\(topic.completedMinutes) / \(topic.estimatedMinutesTotal) min")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)

                                if let goal = topic.goal {
                                    Text(goal.title)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onDelete(perform: deleteTopics)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .navigationTitle(subject.name)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    isPresentingSubjectEditor = true
                } label: {
                    Label("Edit Subject", systemImage: "pencil")
                }

                Button {
                    editingTopic = nil
                    isPresentingTopicEditor = true
                } label: {
                    Label("Add Topic", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isPresentingTopicEditor) {
            TopicEditorView(subject: subject, topic: editingTopic)
        }
        .sheet(isPresented: $isPresentingSubjectEditor) {
            SubjectEditorView(subject: subject)
        }
        .sheet(isPresented: $isPresentingQuickCapture) {
            QuickTopicCaptureView(subject: subject)
        }
    }

    private func deleteTopics(at offsets: IndexSet) {
        do {
            for index in offsets {
                modelContext.delete(topics[index])
            }
            try modelContext.save()
            _ = try planningEngine.regeneratePlan(in: modelContext)
        } catch {
            assertionFailure("Failed to delete topic: \(error)")
        }
    }
}
