import Foundation
import SwiftData

@Model
final class Topic {
    var id: UUID
    var name: String
    var estimatedMinutesTotal: Int
    var completedMinutes: Int
    var weaknessLevel: Int
    var importanceWeight: Double
    var lastStudiedAt: Date?
    var archived: Bool
    var createdAt: Date

    var subject: Subject
    var goal: StudyGoal?

    @Relationship(deleteRule: .cascade, inverse: \StudyTask.topic)
    var tasks: [StudyTask]

    @Relationship(deleteRule: .cascade, inverse: \StudySession.topic)
    var sessions: [StudySession]

    init(
        id: UUID = UUID(),
        subject: Subject,
        goal: StudyGoal? = nil,
        name: String,
        estimatedMinutesTotal: Int,
        completedMinutes: Int = 0,
        weaknessLevel: Int,
        importanceWeight: Double = 1.0,
        lastStudiedAt: Date? = nil,
        archived: Bool = false,
        createdAt: Date = .now
    ) {
        self.id = id
        self.subject = subject
        self.goal = goal
        self.name = name
        self.estimatedMinutesTotal = estimatedMinutesTotal
        self.completedMinutes = completedMinutes
        self.weaknessLevel = weaknessLevel
        self.importanceWeight = importanceWeight
        self.lastStudiedAt = lastStudiedAt
        self.archived = archived
        self.createdAt = createdAt
        self.tasks = []
        self.sessions = []
    }

    var clampedWeakness: Int {
        min(max(weaknessLevel, 1), 5)
    }

    var remainingMinutes: Int {
        max(estimatedMinutesTotal - completedMinutes, 0)
    }

    var progress: Double {
        guard estimatedMinutesTotal > 0 else { return 0 }
        return min(max(Double(completedMinutes) / Double(estimatedMinutesTotal), 0), 1)
    }
}
