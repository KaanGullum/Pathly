import SwiftUI
import SwiftData
import Charts

struct AnalyticsDashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = AnalyticsViewModel()

    var body: some View {
        NavigationStack {
            PathlyScreen {
                ScrollView {
                    VStack(spacing: 16) {
                        DashboardCard {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Progress pulse")
                                    .font(.title2.weight(.bold))
                                    .foregroundStyle(PathlyTheme.ink)

                                HStack(spacing: 12) {
                                    MetricTile(
                                        title: "This Week",
                                        value: "\(viewModel.snapshot.weeklyMinutes) min"
                                    )
                                    MetricTile(
                                        title: "Completion",
                                        value: "\(Int(viewModel.snapshot.completionRate * 100))%"
                                    )
                                    MetricTile(
                                        title: "Overdue",
                                        value: "\(viewModel.snapshot.overdueCount)"
                                    )
                                }
                            }
                        }

                        if !viewModel.snapshot.weeklyMinutesSeries.isEmpty {
                            DashboardCard {
                                Text("Weekly study minutes")
                                    .font(.headline)
                                    .foregroundStyle(PathlyTheme.ink)

                                Chart(viewModel.snapshot.weeklyMinutesSeries) { point in
                                    BarMark(
                                        x: .value("Day", point.date, unit: .day),
                                        y: .value("Minutes", point.minutes)
                                    )
                                    .foregroundStyle(PathlyTheme.accent.gradient)
                                    .cornerRadius(8)
                                }
                                .frame(height: 180)
                            }
                        }

                        DashboardCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Subject progress")
                                    .font(.headline)
                                    .foregroundStyle(PathlyTheme.ink)

                                if viewModel.snapshot.subjectProgress.isEmpty {
                                    Text("Complete a bit of setup to unlock subject progress.")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                } else {
                                    ForEach(viewModel.snapshot.subjectProgress) { item in
                                        VStack(alignment: .leading, spacing: 6) {
                                            HStack {
                                                Text(item.subject.name)
                                                    .font(.subheadline.weight(.semibold))
                                                Spacer()
                                                Text("\(Int(item.progress * 100))%")
                                                    .font(.caption.weight(.semibold))
                                                    .foregroundStyle(.secondary)
                                            }
                                            ProgressView(value: item.progress)
                                                .tint(PathlyTheme.subjectColor(named: item.subject.colorName))
                                        }
                                    }
                                }
                            }
                        }

                        DashboardCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Weakest topics")
                                    .font(.headline)
                                    .foregroundStyle(PathlyTheme.ink)

                                if viewModel.snapshot.weakestTopics.isEmpty {
                                    Text("No topics yet.")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                } else {
                                    ForEach(viewModel.snapshot.weakestTopics) { item in
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(item.topic.name)
                                                .font(.subheadline.weight(.semibold))
                                            Text(item.reason)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                        }

                        DashboardCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("At-risk topics")
                                    .font(.headline)
                                    .foregroundStyle(PathlyTheme.ink)

                                if viewModel.snapshot.atRiskTopics.isEmpty {
                                    Text("Your plan looks balanced right now.")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                } else {
                                    ForEach(viewModel.snapshot.atRiskTopics) { item in
                                        VStack(alignment: .leading, spacing: 6) {
                                            HStack {
                                                Text(item.topic.name)
                                                    .font(.subheadline.weight(.semibold))
                                                Spacer()
                                                Text("\(Int(item.progress * 100))% done")
                                                    .font(.caption.weight(.medium))
                                                    .foregroundStyle(.secondary)
                                            }
                                            Text(item.reason)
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
            .navigationTitle("Analytics")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.load(in: modelContext)
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                }
            }
            .task {
                viewModel.load(in: modelContext)
            }
        }
    }
}
