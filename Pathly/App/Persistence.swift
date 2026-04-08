import SwiftData

enum PathlyPersistence {
    static let schema = Schema([
        UserProfile.self,
        StudyGoal.self,
        Subject.self,
        Topic.self,
        AvailabilityBlock.self,
        StudyTask.self,
        StudySession.self
    ])

    static let sharedModelContainer: ModelContainer = {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Failed to create model container: \(error)")
        }
    }()

    @MainActor
    static func previewContainer() -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)

        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            try SampleDataSeeder().seedDemo(in: container.mainContext, replaceExisting: true, regeneratePlan: true)
            return container
        } catch {
            fatalError("Failed to create preview container: \(error)")
        }
    }
}
