import Foundation
import SwiftData

@Model
final class UserProfile {
    var id: UUID
    var displayName: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        displayName: String,
        createdAt: Date = .now
    ) {
        self.id = id
        self.displayName = displayName
        self.createdAt = createdAt
    }
}
