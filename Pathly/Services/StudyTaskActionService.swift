import Foundation
import SwiftData

final class StudyTaskActionService {
    private let planningEngine: PlanningEngine
    private let calendar: Calendar

    init(
        planningEngine: PlanningEngine = PlanningEngine(),
        calendar: Calendar = .current
    ) {
        self.planningEngine = planningEngine
        self.calendar = calendar
    }

    func complete(
        task: StudyTask,
        actualMinutes: Int? = nil,
        difficultyRating: Int? = nil,
        focusRating: Int? = nil,
        notes: String? = nil,
        in context: ModelContext
    ) throws {
        let now = Date()
        let recordedMinutes = max(actualMinutes ?? task.plannedMinutes, 1)

        task.status = .completed
        task.actualMinutes = recordedMinutes
        task.completedAt = now
        task.topic.completedMinutes = min(
            task.topic.completedMinutes + task.plannedMinutes,
            task.topic.estimatedMinutesTotal
        )
        task.topic.lastStudiedAt = now

        let session = StudySession(
            task: task,
            topic: task.topic,
            startedAt: calendar.date(byAdding: .minute, value: -recordedMinutes, to: now) ?? now,
            endedAt: now,
            plannedMinutes: task.plannedMinutes,
            actualMinutes: recordedMinutes,
            difficultyRating: difficultyRating,
            focusRating: focusRating,
            notes: notes?.nilIfBlank
        )
        context.insert(session)

        _ = try planningEngine.regeneratePlan(in: context, referenceDate: now)
    }

    func partial(
        task: StudyTask,
        actualMinutes: Int,
        difficultyRating: Int? = nil,
        focusRating: Int? = nil,
        notes: String? = nil,
        in context: ModelContext
    ) throws {
        if actualMinutes >= task.plannedMinutes {
            try complete(
                task: task,
                actualMinutes: actualMinutes,
                difficultyRating: difficultyRating,
                focusRating: focusRating,
                notes: notes,
                in: context
            )
            return
        }

        let now = Date()
        let creditedMinutes = max(min(actualMinutes, task.plannedMinutes - 1), 1)

        task.status = .partial
        task.actualMinutes = creditedMinutes
        task.completedAt = now
        task.topic.completedMinutes = min(
            task.topic.completedMinutes + creditedMinutes,
            task.topic.estimatedMinutesTotal
        )
        task.topic.lastStudiedAt = now

        let session = StudySession(
            task: task,
            topic: task.topic,
            startedAt: calendar.date(byAdding: .minute, value: -creditedMinutes, to: now) ?? now,
            endedAt: now,
            plannedMinutes: task.plannedMinutes,
            actualMinutes: creditedMinutes,
            difficultyRating: difficultyRating,
            focusRating: focusRating,
            notes: notes?.nilIfBlank
        )
        context.insert(session)

        _ = try planningEngine.regeneratePlan(in: context, referenceDate: now)
    }

    func skip(task: StudyTask, in context: ModelContext) throws {
        task.status = .skipped
        task.actualMinutes = 0
        task.completedAt = Date()
        _ = try planningEngine.regeneratePlan(in: context)
    }
}

private extension String {
    var nilIfBlank: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
