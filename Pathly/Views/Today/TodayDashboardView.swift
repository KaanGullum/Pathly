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
                            ForEach(todayTasks) { task in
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

                                        HStack {
                                            Label("\(task.plannedMinutes) min", systemImage: "timer")
                                            Spacer()
                                            if !task.prioritySummary.isEmpty {
                                                Text(task.prioritySummary.capitalized)
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                        .font(.caption)

                                        if task.status == .planned {
                                            HStack(spacing: 10) {
                                                Button("Start") {
                                                    selectedTask = task
                                                }
                                                .buttonStyle(.bordered)

                                                Button("Complete") {
                                                    viewModel.complete(task: task, in: modelContext)
                                                    analyticsViewModel.load(in: modelContext)
                                                }
                                                .buttonStyle(.borderedProminent)
                                                .tint(PathlyTheme.accent)

                                                Button("Skip") {
                                                    viewModel.skip(task: task, in: modelContext)
                                                    analyticsViewModel.load(in: modelContext)
                                                }
                                                .buttonStyle(.bordered)
                                                .tint(.pink)
                                            }
                                        } else if task.status == .partial {
                                            Text("Partial session recorded: \(task.actualMinutes ?? 0) minutes")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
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

    private var heroCard: some View {
        DashboardCard {
            VStack(alignment: .leading, spacing: 14) {
                Text(greeting)
                    .font(.title.weight(.bold))
                    .foregroundStyle(PathlyTheme.ink)

                Text(todayTasks.isEmpty ? "Nothing scheduled yet." : "Here’s the plan your engine built for today.")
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

    private var greeting: String {
        let hour = calendar.component(.hour, from: .now)
        let prefix: String
        switch hour {
        case 0..<12:
            prefix = "Good morning"
        case 12..<18:
            prefix = "Good afternoon"
        default:
            prefix = "Good evening"
        }
        let name = profiles.first?.displayName ?? "Student"
        return "\(prefix), \(name)"
    }

    private func refreshAll() {
        viewModel.refreshPlan(in: modelContext)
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
