import Foundation
import SwiftData

@Model
final class StudySession {
    var id: UUID
    var startedAt: Date
    var endedAt: Date?
    var plannedMinutes: Int
    var actualMinutes: Int?
    var difficultyRating: Int?
    var focusRating: Int?
    var notes: String?

    var task: StudyTask?
    var topic: Topic

    init(
        id: UUID = UUID(),
        task: StudyTask? = nil,
        topic: Topic,
        startedAt: Date = .now,
        endedAt: Date? = nil,
        plannedMinutes: Int,
        actualMinutes: Int? = nil,
        difficultyRating: Int? = nil,
        focusRating: Int? = nil,
        notes: String? = nil
    ) {
        self.id = id
        self.task = task
        self.topic = topic
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.plannedMinutes = plannedMinutes
        self.actualMinutes = actualMinutes
        self.difficultyRating = difficultyRating
        self.focusRating = focusRating
        self.notes = notes
    }
}
