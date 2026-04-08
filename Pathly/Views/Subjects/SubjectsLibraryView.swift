import SwiftUI
import SwiftData

struct SubjectsLibraryView: View {
    @Query(sort: [SortDescriptor(\Subject.name)]) private var subjects: [Subject]
    @Query(sort: [SortDescriptor(\StudyGoal.targetDate)]) private var goals: [StudyGoal]
    @Query(sort: [SortDescriptor(\AvailabilityBlock.weekdayValue)]) private var availability: [AvailabilityBlock]

    @State private var isPresentingSubjectEditor = false

    var body: some View {
        NavigationStack {
            PathlyScreen {
                ScrollView {
                    VStack(spacing: 16) {
                        DashboardCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Your study library")
                                    .font(.title2.weight(.bold))
                                    .foregroundStyle(PathlyTheme.ink)

                                Text("Manage subjects, target dates, and weekly availability from one place.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)

                                HStack(spacing: 12) {
                                    MetricTile(title: "Subjects", value: "\(subjects.count)")
                                    MetricTile(title: "Goals", value: "\(goals.count)")
                                    MetricTile(title: "Blocks", value: "\(availability.count)")
                                }
                            }
                        }

                        NavigationLink {
                            GoalsManagementView()
                        } label: {
                            DashboardCard {
                                HStack {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("Goals")
                                            .font(.headline)
                                            .foregroundStyle(PathlyTheme.ink)
                                        Text("Add exam dates to drive urgency scoring.")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundStyle(.tertiary)
                                }
                            }
                        }
                        .buttonStyle(.plain)

                        NavigationLink {
                            AvailabilityEditorView()
                        } label: {
                            DashboardCard {
                                HStack {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("Availability")
                                            .font(.headline)
                                            .foregroundStyle(PathlyTheme.ink)
                                        Text("Keep plans realistic with weekly study blocks.")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundStyle(.tertiary)
                                }
                            }
                        }
                        .buttonStyle(.plain)

                        if subjects.isEmpty {
                            EmptyStateView(
                                systemImage: "books.vertical",
                                title: "No subjects yet",
                                message: "Add your first subject to start building a meaningful study plan.",
                                actionTitle: "Add Subject"
                            ) {
                                isPresentingSubjectEditor = true
                            }
                        } else {
                            ForEach(subjects) { subject in
                                NavigationLink {
                                    SubjectDetailView(subject: subject)
                                } label: {
                                    DashboardCard {
                                        VStack(alignment: .leading, spacing: 10) {
                                            HStack {
                                                Circle()
                                                    .fill(PathlyTheme.subjectColor(named: subject.colorName))
                                                    .frame(width: 12, height: 12)
                                                Text(subject.name)
                                                    .font(.headline)
                                                    .foregroundStyle(PathlyTheme.ink)
                                                Spacer()
                                                Text("\(subject.topics.count) topics")
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }

                                            ProgressView(value: subject.progress)
                                                .tint(PathlyTheme.subjectColor(named: subject.colorName))

                                            Text("\(subject.totalCompletedMinutes) / \(max(subject.totalEstimatedMinutes, 0)) min complete")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 18)
                }
            }
            .navigationTitle("Subjects")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isPresentingSubjectEditor = true
                    } label: {
                        Label("Add Subject", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $isPresentingSubjectEditor) {
                SubjectEditorView()
            }
        }
    }
}
