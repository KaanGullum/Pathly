import Foundation
import SwiftData

final class SampleDataSeeder {
    private let planningEngine: PlanningEngine
    private let calendar: Calendar

    init(
        planningEngine: PlanningEngine = PlanningEngine(),
        calendar: Calendar = .current
    ) {
        self.planningEngine = planningEngine
        self.calendar = calendar
    }

    func clearAll(in context: ModelContext) throws {
        try context.fetch(FetchDescriptor<StudySession>()).forEach(context.delete)
        try context.fetch(FetchDescriptor<StudyTask>()).forEach(context.delete)
        try context.fetch(FetchDescriptor<AvailabilityBlock>()).forEach(context.delete)
        try context.fetch(FetchDescriptor<Topic>()).forEach(context.delete)
        try context.fetch(FetchDescriptor<Subject>()).forEach(context.delete)
        try context.fetch(FetchDescriptor<StudyGoal>()).forEach(context.delete)
        try context.fetch(FetchDescriptor<UserProfile>()).forEach(context.delete)
        try context.save()
    }

    func seedDemo(
        in context: ModelContext,
        replaceExisting: Bool = true,
        regeneratePlan: Bool = true
    ) throws {
        if replaceExisting {
            try clearAll(in: context)
        }

        let today = calendar.startOfDay(for: .now)
        let profile = UserProfile(displayName: "Pathly Demo")
        let databaseGoal = StudyGoal(
            title: "Database Midterm",
            targetDate: calendar.date(byAdding: .day, value: 10, to: today) ?? today
        )
        let systemsGoal = StudyGoal(
            title: "Systems Final",
            targetDate: calendar.date(byAdding: .day, value: 21, to: today) ?? today
        )

        let database = Subject(name: "Database", colorName: "Lagoon")
        let operatingSystems = Subject(name: "Operating Systems", colorName: "Sunset")
        let networks = Subject(name: "Computer Networks", colorName: "Cobalt")

        let topics = [
            Topic(subject: database, goal: databaseGoal, name: "Normalization", estimatedMinutesTotal: 240, weaknessLevel: 5, importanceWeight: 1.3),
            Topic(subject: database, goal: databaseGoal, name: "SQL Queries", estimatedMinutesTotal: 210, weaknessLevel: 3, importanceWeight: 1.0),
            Topic(subject: database, goal: databaseGoal, name: "Keys", estimatedMinutesTotal: 120, weaknessLevel: 2, importanceWeight: 0.9),
            Topic(subject: operatingSystems, goal: systemsGoal, name: "CPU Scheduling", estimatedMinutesTotal: 220, weaknessLevel: 4, importanceWeight: 1.2),
            Topic(subject: operatingSystems, goal: systemsGoal, name: "Threads", estimatedMinutesTotal: 180, weaknessLevel: 3, importanceWeight: 1.0),
            Topic(subject: operatingSystems, goal: systemsGoal, name: "Deadlocks", estimatedMinutesTotal: 170, weaknessLevel: 3, importanceWeight: 1.1),
            Topic(subject: networks, goal: systemsGoal, name: "Subnetting", estimatedMinutesTotal: 240, weaknessLevel: 5, importanceWeight: 1.35),
            Topic(subject: networks, goal: systemsGoal, name: "Routing", estimatedMinutesTotal: 160, weaknessLevel: 3, importanceWeight: 1.0),
            Topic(subject: networks, goal: systemsGoal, name: "Transport Layer", estimatedMinutesTotal: 190, weaknessLevel: 2, importanceWeight: 1.0)
        ]

        let blocks = Weekday.allCases.flatMap { weekday -> [AvailabilityBlock] in
            switch weekday {
            case .monday, .tuesday, .wednesday, .thursday, .friday:
                return [
                    AvailabilityBlock(
                        weekday: weekday,
                        startHour: 19,
                        startMinute: 0,
                        endHour: 20,
                        endMinute: 30
                    )
                ]
            case .saturday, .sunday:
                return [
                    AvailabilityBlock(
                        weekday: weekday,
                        startHour: 10,
                        startMinute: 0,
                        endHour: 13,
                        endMinute: 0
                    )
                ]
            }
        }

        context.insert(profile)
        context.insert(databaseGoal)
        context.insert(systemsGoal)
        context.insert(database)
        context.insert(operatingSystems)
        context.insert(networks)
        topics.forEach(context.insert)
        blocks.forEach(context.insert)
        try context.save()

        if regeneratePlan {
            _ = try planningEngine.regeneratePlan(in: context)
        }
    }
}
