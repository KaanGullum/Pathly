import Foundation
import SwiftData

@Model
final class AvailabilityBlock {
    var id: UUID
    var weekdayValue: Int
    var startHour: Int
    var startMinute: Int
    var endHour: Int
    var endMinute: Int
    var maxMinutesOverride: Int?

    init(
        id: UUID = UUID(),
        weekday: Weekday,
        startHour: Int,
        startMinute: Int,
        endHour: Int,
        endMinute: Int,
        maxMinutesOverride: Int? = nil
    ) {
        self.id = id
        self.weekdayValue = weekday.rawValue
        self.startHour = startHour
        self.startMinute = startMinute
        self.endHour = endHour
        self.endMinute = endMinute
        self.maxMinutesOverride = maxMinutesOverride
    }

    var weekday: Weekday {
        get { Weekday(rawValue: weekdayValue) ?? .monday }
        set { weekdayValue = newValue.rawValue }
    }

    var durationMinutes: Int {
        let start = (startHour * 60) + startMinute
        let end = (endHour * 60) + endMinute
        return max(end - start, 0)
    }

    var effectiveMinutes: Int {
        guard let maxMinutesOverride else { return durationMinutes }
        return min(max(maxMinutesOverride, 0), durationMinutes)
    }

    var timeRangeLabel: String {
        String(format: "%02d:%02d-%02d:%02d", startHour, startMinute, endHour, endMinute)
    }
}
