import Foundation
import SwiftData

@Model
final class StudyGoal {
    var id: UUID
    var title: String
    var targetDate: Date
    var notes: String?
    var createdAt: Date

    @Relationship(deleteRule: .nullify, inverse: \Topic.goal)
    var topics: [Topic]

    init(
        id: UUID = UUID(),
        title: String,
        targetDate: Date,
        notes: String? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.targetDate = targetDate
        self.notes = notes
        self.createdAt = createdAt
        self.topics = []
    }
}
