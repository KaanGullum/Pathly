import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class OnboardingViewModel {
    var currentStep = 0
    var displayName = ""
    var errorMessage: String?
    var isWorking = false

    private let planningEngine: PlanningEngine
    private let sampleDataSeeder: SampleDataSeeder

    init(
        planningEngine: PlanningEngine = PlanningEngine(),
        sampleDataSeeder: SampleDataSeeder = SampleDataSeeder()
    ) {
        self.planningEngine = planningEngine
        self.sampleDataSeeder = sampleDataSeeder
    }

    func load(profile: UserProfile?) {
        if displayName.isEmpty {
            displayName = profile?.displayName ?? ""
        }
    }

    func saveProfile(existingProfile: UserProfile?, in context: ModelContext) throws {
        let finalName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        if let existingProfile {
            existingProfile.displayName = finalName.isEmpty ? "Student" : finalName
        } else {
            context.insert(UserProfile(displayName: finalName.isEmpty ? "Student" : finalName))
        }
        try context.save()
    }

    func finish(
        existingProfile: UserProfile?,
        subjectCount: Int,
        topicCount: Int,
        availabilityCount: Int,
        in context: ModelContext
    ) -> Bool {
        guard subjectCount > 0, topicCount > 0 else {
            errorMessage = "Add at least one subject and one topic before generating your first plan."
            return false
        }

        guard availabilityCount > 0 else {
            errorMessage = "Add at least one availability block so Pathly can plan realistic days."
            return false
        }

        isWorking = true
        defer { isWorking = false }

        do {
            try saveProfile(existingProfile: existingProfile, in: context)
            _ = try planningEngine.regeneratePlan(in: context)
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func loadDemo(in context: ModelContext) -> Bool {
        isWorking = true
        defer { isWorking = false }

        do {
            try sampleDataSeeder.seedDemo(in: context, replaceExisting: true, regeneratePlan: true)
            displayName = "Pathly Demo"
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func nextStep() {
        currentStep = min(currentStep + 1, 3)
    }

    func previousStep() {
        currentStep = max(currentStep - 1, 0)
    }
}
