import Foundation
import SwiftData

@Model
final class Subject {
    var id: UUID
    var name: String
    var colorName: String?
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \Topic.subject)
    var topics: [Topic]

    init(
        id: UUID = UUID(),
        name: String,
        colorName: String? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.colorName = colorName
        self.createdAt = createdAt
        self.topics = []
    }

    var totalEstimatedMinutes: Int {
        topics.reduce(0) { $0 + $1.estimatedMinutesTotal }
    }

    var totalCompletedMinutes: Int {
        topics.reduce(0) { $0 + $1.completedMinutes }
    }

    var progress: Double {
        guard totalEstimatedMinutes > 0 else { return 0 }
        return min(max(Double(totalCompletedMinutes) / Double(totalEstimatedMinutes), 0), 1)
    }
}
