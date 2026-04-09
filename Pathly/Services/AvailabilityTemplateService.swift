import Foundation
import SwiftData

struct AvailabilityTemplateApplyResult {
    let insertedCount: Int
    let duplicateCount: Int
}

enum AvailabilityTemplate: String, CaseIterable, Identifiable {
    case weeknightFlow
    case balancedWeek
    case weekendDeepWork

    var id: String { rawValue }

    var title: String {
        switch self {
        case .weeknightFlow:
            return PathlyL10n.string("template.weeknight_flow.title", fallback: "Weeknight Flow")
        case .balancedWeek:
            return PathlyL10n.string("template.balanced_week.title", fallback: "Balanced Week")
        case .weekendDeepWork:
            return PathlyL10n.string("template.weekend_deep_work.title", fallback: "Weekend Deep Work")
        }
    }

    var detail: String {
        switch self {
        case .weeknightFlow:
            return PathlyL10n.string(
                "template.weeknight_flow.detail",
                fallback: "Mon to Thu, 19:00 to 21:00. A light routine that is easy to maintain."
            )
        case .balancedWeek:
            return PathlyL10n.string(
                "template.balanced_week.detail",
                fallback: "Mon, Wed, Fri evenings plus a longer Saturday session."
            )
        case .weekendDeepWork:
            return PathlyL10n.string(
                "template.weekend_deep_work.detail",
                fallback: "Longer Saturday and Sunday blocks for catch-up or exam prep."
            )
        }
    }

    var blocks: [AvailabilityTemplateBlock] {
        switch self {
        case .weeknightFlow:
            return [
                .init(weekday: .monday, startHour: 19, startMinute: 0, endHour: 21, endMinute: 0),
                .init(weekday: .tuesday, startHour: 19, startMinute: 0, endHour: 21, endMinute: 0),
                .init(weekday: .wednesday, startHour: 19, startMinute: 0, endHour: 21, endMinute: 0),
                .init(weekday: .thursday, startHour: 19, startMinute: 0, endHour: 21, endMinute: 0)
            ]
        case .balancedWeek:
            return [
                .init(weekday: .monday, startHour: 18, startMinute: 30, endHour: 20, endMinute: 30),
                .init(weekday: .wednesday, startHour: 18, startMinute: 30, endHour: 20, endMinute: 30),
                .init(weekday: .friday, startHour: 18, startMinute: 30, endHour: 20, endMinute: 0),
                .init(weekday: .saturday, startHour: 10, startMinute: 0, endHour: 13, endMinute: 0)
            ]
        case .weekendDeepWork:
            return [
                .init(weekday: .saturday, startHour: 10, startMinute: 0, endHour: 13, endMinute: 0),
                .init(weekday: .saturday, startHour: 15, startMinute: 0, endHour: 17, endMinute: 0),
                .init(weekday: .sunday, startHour: 10, startMinute: 30, endHour: 13, endMinute: 30)
            ]
        }
    }
}

final class AvailabilityTemplateService {
    func apply(
        _ template: AvailabilityTemplate,
        in context: ModelContext
    ) throws -> AvailabilityTemplateApplyResult {
        var existingBlocks = try context.fetch(
            FetchDescriptor<AvailabilityBlock>(
                sortBy: [
                    SortDescriptor(\.weekdayValue),
                    SortDescriptor(\.startHour),
                    SortDescriptor(\.startMinute)
                ]
            )
        )

        var insertedCount = 0
        var duplicateCount = 0

        for blueprint in template.blocks {
            let isDuplicate = existingBlocks.contains { block in
                block.weekday == blueprint.weekday &&
                block.startHour == blueprint.startHour &&
                block.startMinute == blueprint.startMinute &&
                block.endHour == blueprint.endHour &&
                block.endMinute == blueprint.endMinute &&
                block.maxMinutesOverride == blueprint.maxMinutesOverride
            }

            guard !isDuplicate else {
                duplicateCount += 1
                continue
            }

            let block = AvailabilityBlock(
                weekday: blueprint.weekday,
                startHour: blueprint.startHour,
                startMinute: blueprint.startMinute,
                endHour: blueprint.endHour,
                endMinute: blueprint.endMinute,
                maxMinutesOverride: blueprint.maxMinutesOverride
            )
            context.insert(block)
            existingBlocks.append(block)
            insertedCount += 1
        }

        return AvailabilityTemplateApplyResult(
            insertedCount: insertedCount,
            duplicateCount: duplicateCount
        )
    }
}

struct AvailabilityTemplateBlock {
    let weekday: Weekday
    let startHour: Int
    let startMinute: Int
    let endHour: Int
    let endMinute: Int
    let maxMinutesOverride: Int?

    init(
        weekday: Weekday,
        startHour: Int,
        startMinute: Int,
        endHour: Int,
        endMinute: Int,
        maxMinutesOverride: Int? = nil
    ) {
        self.weekday = weekday
        self.startHour = startHour
        self.startMinute = startMinute
        self.endHour = endHour
        self.endMinute = endMinute
        self.maxMinutesOverride = maxMinutesOverride
    }
}
