import SwiftUI
import SwiftData

struct TodayDashboardView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: [SortDescriptor(\UserProfile.createdAt)]) private var profiles: [UserProfile]
    @Query(sort: [SortDescriptor(\StudyTask.scheduledDate), SortDescriptor(\StudyTask.priorityScore, order: .reverse)]) private var tasks: [StudyTask]

    @State private var viewModel = TodayViewModel()
    @State private var analyticsViewModel = AnalyticsViewModel()
    @State private var selectedTask: StudyTask?

    private let calendar = Calendar.current

    var body: some View {
        NavigationStack {
            PathlyScreen {
                ScrollView {
                    VStack(spacing: 16) {
                        heroCard

                        if let recommendedTask {
                            focusCard(for: recommendedTask)
                        }

                        if let warning = analyticsViewModel.snapshot.goalWarnings.first {
                            DashboardCard {
                                Label("Overload risk", systemImage: "exclamationmark.triangle.fill")
                                    .font(.headline)
                                    .foregroundStyle(.orange)
                                Text(warning.message)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        if todayTasks.isEmpty {
                            EmptyStateView(
                                systemImage: "checkmark.circle",
                                title: "No tasks today",
                                message: "You're clear for today. Regenerate your plan or add more topics if you want more structure.",
                                actionTitle: "Refresh Plan"
                            ) {
                                refreshAll()
                            }
                        } else {
                            if !queueTasks.isEmpty {
                                if recommendedTask != nil {
                                    Text("Later today")
                                        .font(.headline)
                                        .foregroundStyle(PathlyTheme.ink)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }

                                ForEach(queueTasks) { task in
                                    taskCard(for: task)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 18)
                }
            }
            .navigationTitle("Today")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        refreshAll()
                    } label: {
                        if viewModel.isRefreshing {
                            ProgressView()
                        } else {
                            Label("Refresh", systemImage: "arrow.clockwise")
                        }
                    }
                }
            }
            .sheet(item: $selectedTask) { task in
                StudySessionSheet(task: task) {
                    analyticsViewModel.load(in: modelContext)
                }
            }
            .alert("Pathly hit a snag", isPresented: .constant(viewModel.errorMessage != nil), actions: {
                Button("OK", role: .cancel) {
                    viewModel.errorMessage = nil
                }
            }, message: {
                Text(viewModel.errorMessage ?? "")
            })
            .task {
                refreshAll()
            }
        }
    }

    private var todayTasks: [StudyTask] {
        tasks
            .filter { calendar.isDateInToday($0.scheduledDate) }
            .sorted {
                let lhsRank = statusRank($0.status)
                let rhsRank = statusRank($1.status)
                if lhsRank == rhsRank {
                    if $0.priorityScore == $1.priorityScore {
                        return $0.createdAt < $1.createdAt
                    }
                    return $0.priorityScore > $1.priorityScore
                }
                return lhsRank < rhsRank
            }
    }

    private var recommendedTask: StudyTask? {
        todayTasks.first { $0.status == .planned }
    }

    private var queueTasks: [StudyTask] {
        guard let recommendedTask else { return todayTasks }
        return todayTasks.filter { $0.id != recommendedTask.id }
    }

    private var plannedTaskCount: Int {
        todayTasks.filter { $0.status == .planned }.count
    }

    private var heroCard: some View {
        DashboardCard {
            VStack(alignment: .leading, spacing: 14) {
                Text(greeting)
                    .font(.title.weight(.bold))
                    .foregroundStyle(PathlyTheme.ink)

                Text(heroMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack(spacing: 12) {
                    MetricTile(
                        title: "Today",
                        value: "\(todayTasks.filter { $0.status == .planned }.reduce(0) { $0 + $1.plannedMinutes }) min",
                        subtitle: "\(todayTasks.filter { $0.status == .planned }.count) planned tasks"
                    )
                    MetricTile(
                        title: "Week",
                        value: "\(analyticsViewModel.snapshot.weeklyMinutes) min",
                        subtitle: "\(Int(analyticsViewModel.snapshot.completionRate * 100))% completion"
                    )
                }
            }
        }
    }

    private var heroMessage: String {
        if let recommendedTask {
            return PathlyL10n.format(
                "today.hero.recommended",
                fallback: "Start with %@, then Pathly will keep the rest of your queue in order.",
                recommendedTask.topic.name
            )
        }

        return todayTasks.isEmpty
            ? PathlyL10n.string("today.hero.empty", fallback: "Nothing scheduled yet.")
            : PathlyL10n.string("today.hero.ready", fallback: "Here’s the plan your engine built for today.")
    }

    private func focusCard(for task: StudyTask) -> some View {
        DashboardCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("Focus now")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(PathlyTheme.accent)

                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(task.topic.name)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(PathlyTheme.ink)

                        Text(task.topic.subject.name)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    StatusBadgeView(status: task.status)
                }

                taskMetaRow(for: task)

                if plannedTaskCount > 1 {
                    Text(remainingSessionsText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                taskActions(for: task, detailLabel: "Log Details", primaryLabel: "Done")
            }
        }
    }

    private func taskCard(for task: StudyTask) -> some View {
        DashboardCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(task.topic.name)
                            .font(.headline)
                            .foregroundStyle(PathlyTheme.ink)

                        Text(task.topic.subject.name)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    StatusBadgeView(status: task.status)
                }

                taskMetaRow(for: task)

                if task.status == .planned {
                    taskActions(for: task, detailLabel: "Log", primaryLabel: "Complete")
                } else if task.status == .partial {
                    Text("Partial session recorded: \(task.actualMinutes ?? 0) minutes")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func taskMetaRow(for task: StudyTask) -> some View {
        HStack {
            Label("\(task.plannedMinutes) min", systemImage: "timer")
            Spacer()
            if !task.prioritySummary.isEmpty {
                Text(task.prioritySummary)
                    .foregroundStyle(.secondary)
            }
        }
        .font(.caption)
    }

    private func taskActions(for task: StudyTask, detailLabel: LocalizedStringKey, primaryLabel: LocalizedStringKey) -> some View {
        HStack(spacing: 10) {
            Button {
                selectedTask = task
            } label: {
                Text(detailLabel)
            }
            .buttonStyle(.bordered)

            Button {
                complete(task)
            } label: {
                Text(primaryLabel)
            }
            .buttonStyle(.borderedProminent)
            .tint(PathlyTheme.accent)

            Button("Skip") {
                skip(task)
            }
            .buttonStyle(.bordered)
            .tint(.pink)
        }
    }

    private var greeting: String {
        let hour = calendar.component(.hour, from: .now)
        let prefix: String
        switch hour {
        case 0..<12:
            prefix = PathlyL10n.string("today.greeting.morning", fallback: "Good morning")
        case 12..<18:
            prefix = PathlyL10n.string("today.greeting.afternoon", fallback: "Good afternoon")
        default:
            prefix = PathlyL10n.string("today.greeting.evening", fallback: "Good evening")
        }
        let savedName = profiles.first?.displayName.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let name = savedName.isEmpty ? PathlyL10n.string("common.student", fallback: "Student") : savedName
        return "\(prefix), \(name)"
    }

    private var remainingSessionsText: String {
        let remainingCount = plannedTaskCount - 1
        let key = remainingCount == 1 ? "today.remaining_sessions.singular" : "today.remaining_sessions.plural"
        let fallback = remainingCount == 1
            ? "%d more planned session after this one."
            : "%d more planned sessions after this one."
        return PathlyL10n.format(key, fallback: fallback, remainingCount)
    }

    private func refreshAll() {
        viewModel.refreshPlan(in: modelContext)
        analyticsViewModel.load(in: modelContext)
    }

    private func complete(_ task: StudyTask) {
        viewModel.complete(task: task, in: modelContext)
        analyticsViewModel.load(in: modelContext)
    }

    private func skip(_ task: StudyTask) {
        viewModel.skip(task: task, in: modelContext)
        analyticsViewModel.load(in: modelContext)
    }

    private func statusRank(_ status: StudyTaskStatus) -> Int {
        switch status {
        case .planned:
            return 0
        case .partial:
            return 1
        case .completed:
            return 2
        case .skipped:
            return 3
        case .missed:
            return 4
        }
    }
}
