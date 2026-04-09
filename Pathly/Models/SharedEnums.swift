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
            return PathlyL10n.string("status.planned", fallback: "Planned")
        case .completed:
            return PathlyL10n.string("status.completed", fallback: "Completed")
        case .partial:
            return PathlyL10n.string("status.partial", fallback: "Partial")
        case .skipped:
            return PathlyL10n.string("status.skipped", fallback: "Skipped")
        case .missed:
            return PathlyL10n.string("status.missed", fallback: "Missed")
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
            return PathlyL10n.string("weekday.short.sunday", fallback: "Sun")
        case .monday:
            return PathlyL10n.string("weekday.short.monday", fallback: "Mon")
        case .tuesday:
            return PathlyL10n.string("weekday.short.tuesday", fallback: "Tue")
        case .wednesday:
            return PathlyL10n.string("weekday.short.wednesday", fallback: "Wed")
        case .thursday:
            return PathlyL10n.string("weekday.short.thursday", fallback: "Thu")
        case .friday:
            return PathlyL10n.string("weekday.short.friday", fallback: "Fri")
        case .saturday:
            return PathlyL10n.string("weekday.short.saturday", fallback: "Sat")
        }
    }

    var longName: String {
        switch self {
        case .sunday:
            return PathlyL10n.string("weekday.long.sunday", fallback: "Sunday")
        case .monday:
            return PathlyL10n.string("weekday.long.monday", fallback: "Monday")
        case .tuesday:
            return PathlyL10n.string("weekday.long.tuesday", fallback: "Tuesday")
        case .wednesday:
            return PathlyL10n.string("weekday.long.wednesday", fallback: "Wednesday")
        case .thursday:
            return PathlyL10n.string("weekday.long.thursday", fallback: "Thursday")
        case .friday:
            return PathlyL10n.string("weekday.long.friday", fallback: "Friday")
        case .saturday:
            return PathlyL10n.string("weekday.long.saturday", fallback: "Saturday")
        }
    }
}
