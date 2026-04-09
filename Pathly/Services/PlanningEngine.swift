import Foundation
import SwiftData

struct TopicPrioritySnapshot: Identifiable {
    let topic: Topic
    let totalScore: Double
    let remainingMinutes: Int
    let summary: String

    var id: UUID { topic.id }
}

struct PlanningSummary {
    let generatedTaskCount: Int
    let scheduledMinutes: Int
}

final class PlanningEngine {
    private struct PlanningTopicState {
        let topic: Topic
        var scheduledMinutes = 0
        var scheduledByDay: [Date: Int] = [:]

        func remainingMinutes() -> Int {
            max(topic.estimatedMinutesTotal - topic.completedMinutes - scheduledMinutes, 0)
        }
    }

    private struct PlanningCandidate {
        let index: Int
        let snapshot: TopicPrioritySnapshot
        let scheduledTodayCount: Int
    }

    private let calendar: Calendar

    init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    func regeneratePlan(
        in context: ModelContext,
        referenceDate: Date = .now,
        horizonDays: Int = 7
    ) throws -> PlanningSummary {
        let dayStart = calendar.startOfDay(for: referenceDate)

        try markOverdueTasks(in: context, before: dayStart)
        try deletePlannedTasks(in: context, from: dayStart)

        let topicDescriptor = FetchDescriptor<Topic>(
            predicate: #Predicate<Topic> { !$0.archived },
            sortBy: [
                SortDescriptor(\.createdAt),
                SortDescriptor(\.name)
            ]
        )
        let availabilityDescriptor = FetchDescriptor<AvailabilityBlock>(
            sortBy: [
                SortDescriptor(\.weekdayValue),
                SortDescriptor(\.startHour),
                SortDescriptor(\.startMinute)
            ]
        )
        let taskHistoryDescriptor = FetchDescriptor<StudyTask>()

        let topics = try context.fetch(topicDescriptor)
        let availabilityBlocks = try context.fetch(availabilityDescriptor)
        let taskHistory = try context.fetch(taskHistoryDescriptor)

        guard !topics.isEmpty, !availabilityBlocks.isEmpty else {
            try context.save()
            return PlanningSummary(generatedTaskCount: 0, scheduledMinutes: 0)
        }

        var missedCountsByTopic = Dictionary(grouping: taskHistory.filter {
            $0.status == .skipped || $0.status == .missed
        }, by: { $0.topic.id }).mapValues(\.count)

        var planningState = topics.map { PlanningTopicState(topic: $0) }
        var generatedTaskCount = 0
        var scheduledMinutes = 0

        for offset in 0...horizonDays {
            guard let day = calendar.date(byAdding: .day, value: offset, to: dayStart) else { continue }

            var remainingCapacity = availableMinutes(on: day, blocks: availabilityBlocks)
            var lastTopicID: UUID?
            var taskIndex = 0

            while remainingCapacity >= 15 {
                let candidates = planningState.enumerated().compactMap { index, state -> PlanningCandidate? in
                    let remainingMinutes = state.remainingMinutes()
                    guard remainingMinutes > 0 else { return nil }

                    let scheduledTodayCount = state.scheduledByDay[day] ?? 0
                    let snapshot = makeSnapshot(
                        for: state.topic,
                        scheduledMinutes: state.scheduledMinutes,
                        missedCount: missedCountsByTopic[state.topic.id, default: 0],
                        scheduledTodayCount: scheduledTodayCount,
                        referenceDate: day
                    )

                    guard snapshot.remainingMinutes > 0 else { return nil }
                    return PlanningCandidate(index: index, snapshot: snapshot, scheduledTodayCount: scheduledTodayCount)
                }

                guard let candidate = pickCandidate(from: candidates, lastTopicID: lastTopicID) else { break }

                let plannedMinutes = nextChunkLength(
                    remainingTopicMinutes: candidate.snapshot.remainingMinutes,
                    remainingDayMinutes: remainingCapacity
                )

                guard plannedMinutes > 0 else { break }

                let scheduledDate = scheduledTimestamp(
                    for: day,
                    blocks: availabilityBlocks,
                    taskIndex: taskIndex
                )
                let task = StudyTask(
                    topic: candidate.snapshot.topic,
                    scheduledDate: scheduledDate,
                    plannedMinutes: plannedMinutes,
                    status: .planned,
                    priorityScore: candidate.snapshot.totalScore,
                    prioritySummary: candidate.snapshot.summary
                )
                context.insert(task)

                planningState[candidate.index].scheduledMinutes += plannedMinutes
                planningState[candidate.index].scheduledByDay[day, default: 0] += 1
                remainingCapacity -= plannedMinutes
                scheduledMinutes += plannedMinutes
                generatedTaskCount += 1
                taskIndex += 1
                lastTopicID = candidate.snapshot.topic.id

                if candidate.snapshot.topic.goal != nil {
                    missedCountsByTopic[candidate.snapshot.topic.id, default: 0] = missedCountsByTopic[candidate.snapshot.topic.id, default: 0]
                }
            }
        }

        try context.save()
        return PlanningSummary(generatedTaskCount: generatedTaskCount, scheduledMinutes: scheduledMinutes)
    }

    func availableMinutes(on day: Date, blocks: [AvailabilityBlock]) -> Int {
        let weekday = calendar.component(.weekday, from: day)
        return blocks
            .filter { $0.weekdayValue == weekday }
            .reduce(0) { $0 + $1.effectiveMinutes }
    }

    private func markOverdueTasks(in context: ModelContext, before cutoff: Date) throws {
        let plannedStatus = StudyTaskStatus.planned.rawValue
        let descriptor = FetchDescriptor<StudyTask>(
            predicate: #Predicate<StudyTask> {
                $0.statusRawValue == plannedStatus && $0.scheduledDate < cutoff
            }
        )

        for task in try context.fetch(descriptor) {
            task.status = .missed
        }
    }

    private func deletePlannedTasks(in context: ModelContext, from startDate: Date) throws {
        let plannedStatus = StudyTaskStatus.planned.rawValue
        let descriptor = FetchDescriptor<StudyTask>(
            predicate: #Predicate<StudyTask> {
                $0.statusRawValue == plannedStatus && $0.scheduledDate >= startDate
            }
        )

        try context.fetch(descriptor).forEach(context.delete)
    }

    private func makeSnapshot(
        for topic: Topic,
        scheduledMinutes: Int,
        missedCount: Int,
        scheduledTodayCount: Int,
        referenceDate: Date
    ) -> TopicPrioritySnapshot {
        let effectiveCompleted = min(topic.completedMinutes + scheduledMinutes, topic.estimatedMinutesTotal)
        let remainingMinutes = max(topic.estimatedMinutesTotal - effectiveCompleted, 0)
        let remainingRatio = topic.estimatedMinutesTotal > 0
            ? 1 - (Double(effectiveCompleted) / Double(topic.estimatedMinutesTotal))
            : 0

        let weaknessBoost = Double(topic.clampedWeakness * 20)
        let urgencyBoost = urgencyBoost(for: topic.goal?.targetDate, referenceDate: referenceDate)
        let recencyBoost = recencyBoost(lastStudiedAt: topic.lastStudiedAt, referenceDate: referenceDate)
        let remainingWorkBoost = max(remainingRatio, 0) * 20
        let missedTaskBoost = Double(min(missedCount * 8, 32))
        let manualWeightBoost = max(topic.importanceWeight, 0.2) * 10
        let repeatPenalty = Double(max(scheduledTodayCount, 0) * 6)

        let totalScore = weaknessBoost
            + urgencyBoost
            + recencyBoost
            + remainingWorkBoost
            + missedTaskBoost
            + manualWeightBoost
            - repeatPenalty

        let summary = buildSummary(
            weaknessBoost: weaknessBoost,
            urgencyBoost: urgencyBoost,
            recencyBoost: recencyBoost,
            remainingWorkBoost: remainingWorkBoost,
            missedTaskBoost: missedTaskBoost,
            manualWeightBoost: manualWeightBoost
        )

        return TopicPrioritySnapshot(
            topic: topic,
            totalScore: totalScore,
            remainingMinutes: remainingMinutes,
            summary: summary
        )
    }

    private func buildSummary(
        weaknessBoost: Double,
        urgencyBoost: Double,
        recencyBoost: Double,
        remainingWorkBoost: Double,
        missedTaskBoost: Double,
        manualWeightBoost: Double
    ) -> String {
        let components = [
            (label: PathlyL10n.string("planning.summary.weak_area", fallback: "weak area"), value: weaknessBoost),
            (label: PathlyL10n.string("planning.summary.near_exam", fallback: "near exam"), value: urgencyBoost),
            (label: PathlyL10n.string("planning.summary.needs_review", fallback: "needs review"), value: recencyBoost),
            (label: PathlyL10n.string("planning.summary.large_backlog", fallback: "large backlog"), value: remainingWorkBoost),
            (label: PathlyL10n.string("planning.summary.recent_misses", fallback: "recent misses"), value: missedTaskBoost),
            (label: PathlyL10n.string("planning.summary.manual_boost", fallback: "manual boost"), value: manualWeightBoost)
        ]
            .filter { $0.value > 0 }
            .sorted { $0.value > $1.value }
            .prefix(2)
            .map(\.label)

        return components.isEmpty
            ? PathlyL10n.string("planning.summary.balanced_review", fallback: "balanced review")
            : components.joined(separator: " + ")
    }

    private func urgencyBoost(for targetDate: Date?, referenceDate: Date) -> Double {
        guard let targetDate else { return 0 }

        let daysUntilTarget = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: referenceDate),
            to: calendar.startOfDay(for: targetDate)
        ).day ?? 999

        switch daysUntilTarget {
        case ...0:
            return 48
        case 1...3:
            return 40
        case 4...7:
            return 30
        case 8...14:
            return 20
        case 15...30:
            return 10
        default:
            return 0
        }
    }

    private func recencyBoost(lastStudiedAt: Date?, referenceDate: Date) -> Double {
        guard let lastStudiedAt else { return 20 }

        let daysSinceStudy = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: lastStudiedAt),
            to: calendar.startOfDay(for: referenceDate)
        ).day ?? 0

        switch daysSinceStudy {
        case ..<0:
            return 0
        case 0...2:
            return 4
        case 3...5:
            return 10
        case 6...:
            return 18
        default:
            return 0
        }
    }

    private func pickCandidate(from candidates: [PlanningCandidate], lastTopicID: UUID?) -> PlanningCandidate? {
        let sorted = candidates.sorted { lhs, rhs in
            if lhs.snapshot.totalScore == rhs.snapshot.totalScore {
                if lhs.scheduledTodayCount == rhs.scheduledTodayCount {
                    return lhs.snapshot.topic.name.localizedCaseInsensitiveCompare(rhs.snapshot.topic.name) == .orderedAscending
                }
                return lhs.scheduledTodayCount < rhs.scheduledTodayCount
            }
            return lhs.snapshot.totalScore > rhs.snapshot.totalScore
        }

        guard let best = sorted.first else { return nil }
        guard
            let lastTopicID,
            best.snapshot.topic.id == lastTopicID,
            sorted.count > 1
        else {
            return best
        }

        let alternative = sorted[1]
        let scoreGap = best.snapshot.totalScore - alternative.snapshot.totalScore
        if alternative.scheduledTodayCount == 0 && scoreGap < 6 {
            return alternative
        }

        return best
    }

    private func nextChunkLength(remainingTopicMinutes: Int, remainingDayMinutes: Int) -> Int {
        let available = min(remainingTopicMinutes, remainingDayMinutes)

        for chunk in [60, 45, 30, 25] where chunk <= available {
            return chunk
        }

        return available >= 15 ? available : 0
    }

    private func scheduledTimestamp(
        for day: Date,
        blocks: [AvailabilityBlock],
        taskIndex: Int
    ) -> Date {
        let weekday = calendar.component(.weekday, from: day)
        let dayStartMinute = blocks
            .filter { $0.weekdayValue == weekday }
            .map { ($0.startHour * 60) + $0.startMinute }
            .min() ?? (8 * 60)

        let scheduledMinutesFromMidnight = dayStartMinute + (taskIndex * 5)
        return calendar.date(byAdding: .minute, value: scheduledMinutesFromMidnight, to: calendar.startOfDay(for: day)) ?? day
    }
}
