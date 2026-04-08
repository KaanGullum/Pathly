import Foundation
import SwiftUI

enum StudyTaskStatus: String, Codable, CaseIterable, Identifiable {
    case planned
    case completed
    case partial
    case skipped
    case missed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .planned:
            return "Planned"
        case .completed:
            return "Completed"
        case .partial:
            return "Partial"
        case .skipped:
            return "Skipped"
        case .missed:
            return "Missed"
        }
    }

    var tint: Color {
        switch self {
        case .planned:
            return PathlyTheme.accent
        case .completed:
            return .green
        case .partial:
            return .orange
        case .skipped:
            return .pink
        case .missed:
            return .red
        }
    }
}

enum Weekday: Int, Codable, CaseIterable, Identifiable {
    case sunday = 1
    case monday = 2
    case tuesday = 3
    case wednesday = 4
    case thursday = 5
    case friday = 6
    case saturday = 7

    var id: Int { rawValue }

    var shortName: String {
        switch self {
        case .sunday:
            return "Sun"
        case .monday:
            return "Mon"
        case .tuesday:
            return "Tue"
        case .wednesday:
            return "Wed"
        case .thursday:
            return "Thu"
        case .friday:
            return "Fri"
        case .saturday:
            return "Sat"
        }
    }

    var longName: String {
        switch self {
        case .sunday:
            return "Sunday"
        case .monday:
            return "Monday"
        case .tuesday:
            return "Tuesday"
        case .wednesday:
            return "Wednesday"
        case .thursday:
            return "Thursday"
        case .friday:
            return "Friday"
        case .saturday:
            return "Saturday"
        }
    }
}
