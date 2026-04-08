import Foundation
import SwiftData

@Model
final class StudyTask {
    var id: UUID
    var scheduledDate: Date
    var plannedMinutes: Int
    var statusRawValue: String
    var createdAt: Date
    var completedAt: Date?
    var actualMinutes: Int?
    var priorityScore: Double
    var prioritySummary: String

    var topic: Topic

    init(
        id: UUID = UUID(),
        topic: Topic,
        scheduledDate: Date,
        plannedMinutes: Int,
        status: StudyTaskStatus = .planned,
        createdAt: Date = .now,
        completedAt: Date? = nil,
        actualMinutes: Int? = nil,
        priorityScore: Double = 0,
        prioritySummary: String = ""
    ) {
        self.id = id
        self.topic = topic
        self.scheduledDate = scheduledDate
        self.plannedMinutes = plannedMinutes
        self.statusRawValue = status.rawValue
        self.createdAt = createdAt
        self.completedAt = completedAt
        self.actualMinutes = actualMinutes
        self.priorityScore = priorityScore
        self.prioritySummary = prioritySummary
    }

    var status: StudyTaskStatus {
        get { StudyTaskStatus(rawValue: statusRawValue) ?? .planned }
        set { statusRawValue = newValue.rawValue }
    }

    var creditedMinutes: Int {
        switch status {
        case .completed:
            return plannedMinutes
        case .partial:
            return min(actualMinutes ?? 0, plannedMinutes)
        case .planned, .skipped, .missed:
            return 0
        }
    }
}
