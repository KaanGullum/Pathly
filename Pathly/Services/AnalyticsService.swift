import Foundation
import SwiftData

struct DailyMinutesPoint: Identifiable {
    let date: Date
    let minutes: Int

    var id: Date { date }
}

struct SubjectProgressItem: Identifiable {
    let subject: Subject
    let progress: Double
    let completedMinutes: Int
    let totalMinutes: Int

    var id: UUID { subject.id }
}

struct TopicRiskItem: Identifiable {
    let topic: Topic
    let score: Double
    let progress: Double
    let remainingMinutes: Int
    let reason: String

    var id: UUID { topic.id }
}

struct GoalCapacityWarning: Identifiable {
    let goal: StudyGoal
    let minutesOverCapacity: Int

    var id: UUID { goal.id }

    var message: String {
        PathlyL10n.format(
            "analytics.goal_warning.message",
            fallback: "%@ needs about %d more minutes than your current availability before %@.",
            goal.title,
            minutesOverCapacity,
            PathlyL10n.abbreviatedDate(goal.targetDate)
        )
    }
}

struct AnalyticsSnapshot {
    var weeklyMinutes = 0
    var completionRate = 0.0
    var overdueCount = 0
    var weeklyMinutesSeries: [DailyMinutesPoint] = []
    var subjectProgress: [SubjectProgressItem] = []
    var weakestTopics: [TopicRiskItem] = []
    var atRiskTopics: [TopicRiskItem] = []
    var goalWarnings: [GoalCapacityWarning] = []

    static let empty = AnalyticsSnapshot()
}

final class AnalyticsService {
    private let calendar: Calendar
    private let planningEngine: PlanningEngine

    init(
        calendar: Calendar = .current,
        planningEngine: PlanningEngine = PlanningEngine()
    ) {
        self.calendar = calendar
        self.planningEngine = planningEngine
    }

    func snapshot(in context: ModelContext, referenceDate: Date = .now) throws -> AnalyticsSnapshot {
        let topics = try context.fetch(FetchDescriptor<Topic>(predicate: #Predicate<Topic> { !$0.archived }))
        let subjects = try context.fetch(FetchDescriptor<Subject>(sortBy: [SortDescriptor(\.name)]))
        let goals = try context.fetch(FetchDescriptor<StudyGoal>(sortBy: [SortDescriptor(\.targetDate)]))
        let tasks = try context.fetch(FetchDescriptor<StudyTask>())
        let sessions = try context.fetch(FetchDescriptor<StudySession>())
        let blocks = try context.fetch(FetchDescriptor<AvailabilityBlock>())

        let today = calendar.startOfDay(for: referenceDate)
        let weeklyRange = (0..<7).compactMap { dayOffset in
            calendar.date(byAdding: .day, value: -6 + dayOffset, to: today)
        }

        let weeklySeries = weeklyRange.map { day -> DailyMinutesPoint in
            let dayMinutes = sessions
                .filter { session in
                    let anchor = session.endedAt ?? session.startedAt
                    return calendar.isDate(anchor, inSameDayAs: day)
                }
                .reduce(0) { $0 + ($1.actualMinutes ?? $1.plannedMinutes) }

            return DailyMinutesPoint(date: day, minutes: dayMinutes)
        }

        let weeklyMinutes = weeklySeries.reduce(0) { $0 + $1.minutes }
        let completedWindowTasks = tasks.filter {
            guard let weekStart = weeklyRange.first else { return false }
            return $0.scheduledDate >= weekStart && $0.scheduledDate <= referenceDate
        }
        let completionDenominator = completedWindowTasks
            .filter { $0.status != .planned }
            .reduce(0) { $0 + max($1.plannedMinutes, 1) }
        let completionNumerator = completedWindowTasks
            .reduce(0) { $0 + $1.creditedMinutes }
        let completionRate = completionDenominator == 0
            ? 0
            : min(max(Double(completionNumerator) / Double(completionDenominator), 0), 1)

        let overdueCount = tasks.filter {
            ($0.status == .missed) || ($0.status == .planned && $0.scheduledDate < today)
        }.count

        let subjectProgress = subjects.map { subject in
            SubjectProgressItem(
                subject: subject,
                progress: subject.progress,
                completedMinutes: subject.totalCompletedMinutes,
                totalMinutes: max(subject.totalEstimatedMinutes, 1)
            )
        }

        let weakestTopics = topics
            .sorted {
                if $0.clampedWeakness == $1.clampedWeakness {
                    return $0.progress < $1.progress
                }
                return $0.clampedWeakness > $1.clampedWeakness
            }
            .prefix(5)
            .map {
                TopicRiskItem(
                    topic: $0,
                    score: Double($0.clampedWeakness),
                    progress: $0.progress,
                    remainingMinutes: $0.remainingMinutes,
                    reason: PathlyL10n.format(
                        "analytics.weakness.reason",
                        fallback: "Weakness %d / 5",
                        $0.clampedWeakness
                    )
                )
            }

        let atRiskTopics = topics
            .map { topic in
                TopicRiskItem(
                    topic: topic,
                    score: riskScore(for: topic, tasks: tasks, referenceDate: referenceDate),
                    progress: topic.progress,
                    remainingMinutes: topic.remainingMinutes,
                    reason: riskReason(for: topic, tasks: tasks, referenceDate: referenceDate)
                )
            }
            .sorted { $0.score > $1.score }
            .prefix(5)
            .map { $0 }

        let goalWarnings = goals.compactMap { goal -> GoalCapacityWarning? in
            let goalTopics = topics.filter { $0.goal?.id == goal.id }
            guard !goalTopics.isEmpty else { return nil }

            let remainingMinutes = goalTopics.reduce(0) { $0 + $1.remainingMinutes }
            let capacity = availableMinutes(
                from: today,
                through: goal.targetDate,
                blocks: blocks
            )
            let overflow = remainingMinutes - capacity
            guard overflow > 0 else { return nil }
            return GoalCapacityWarning(goal: goal, minutesOverCapacity: overflow)
        }

        var snapshot = AnalyticsSnapshot.empty
        snapshot.weeklyMinutes = weeklyMinutes
        snapshot.completionRate = completionRate
        snapshot.overdueCount = overdueCount
        snapshot.weeklyMinutesSeries = weeklySeries
        snapshot.subjectProgress = subjectProgress
        snapshot.weakestTopics = weakestTopics
        snapshot.atRiskTopics = atRiskTopics
        snapshot.goalWarnings = goalWarnings
        return snapshot
    }

    private func riskScore(for topic: Topic, tasks: [StudyTask], referenceDate: Date) -> Double {
        let missedCount = tasks.filter {
            $0.topic.id == topic.id && ($0.status == .skipped || $0.status == .missed)
        }.count
        let urgency = urgencyWeight(for: topic.goal?.targetDate, referenceDate: referenceDate)
        let progressPenalty = (1 - topic.progress) * 50
        let weaknessPenalty = Double(topic.clampedWeakness * 6)
        let missedPenalty = Double(missedCount * 10)
        return urgency + progressPenalty + weaknessPenalty + missedPenalty
    }

    private func riskReason(for topic: Topic, tasks: [StudyTask], referenceDate: Date) -> String {
        let missedCount = tasks.filter {
            $0.topic.id == topic.id && ($0.status == .skipped || $0.status == .missed)
        }.count

        if urgencyWeight(for: topic.goal?.targetDate, referenceDate: referenceDate) >= 30 {
            return PathlyL10n.string("analytics.risk.deadline_close", fallback: "Deadline is close")
        }
        if missedCount > 0 {
            return PathlyL10n.format(
                missedCount == 1 ? "analytics.risk.missed_task.singular" : "analytics.risk.missed_task.plural",
                fallback: missedCount == 1 ? "%d recent missed task" : "%d recent missed tasks",
                missedCount
            )
        }
        if topic.progress < 0.4 {
            return PathlyL10n.string("analytics.risk.low_progress", fallback: "Low completion progress")
        }
        return PathlyL10n.string("analytics.risk.attention_soon", fallback: "Needs attention soon")
    }

    private func urgencyWeight(for targetDate: Date?, referenceDate: Date) -> Double {
        guard let targetDate else { return 0 }
        return urgencyDaysWeight(targetDate: targetDate, referenceDate: referenceDate)
    }

    private func urgencyDaysWeight(targetDate: Date, referenceDate: Date) -> Double {
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: referenceDate),
            to: calendar.startOfDay(for: targetDate)
        ).day ?? 999

        switch days {
        case ...0:
            return 45
        case 1...3:
            return 35
        case 4...7:
            return 28
        case 8...14:
            return 18
        case 15...30:
            return 10
        default:
            return 0
        }
    }

    private func availableMinutes(from startDate: Date, through endDate: Date, blocks: [AvailabilityBlock]) -> Int {
        guard endDate >= startDate else { return 0 }

        var total = 0
        var current = calendar.startOfDay(for: startDate)
        let lastDay = calendar.startOfDay(for: endDate)

        while current <= lastDay {
            total += planningEngine.availableMinutes(on: current, blocks: blocks)
            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: current) else { break }
            current = nextDay
        }

        return total
    }
}
