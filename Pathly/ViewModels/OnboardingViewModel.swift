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

    init(
        planningEngine: PlanningEngine = PlanningEngine()
    ) {
        self.planningEngine = planningEngine
    }

    func load(profile: UserProfile?) {
        if displayName.isEmpty {
            let savedName = profile?.displayName.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            displayName = savedName == "Student" ? "" : savedName
        }
    }

    func saveProfile(existingProfile: UserProfile?, in context: ModelContext) throws {
        let finalName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        if let existingProfile {
            existingProfile.displayName = finalName
        } else {
            context.insert(UserProfile(displayName: finalName))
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
            errorMessage = PathlyL10n.string(
                "error.onboarding.subject_topic_required",
                fallback: "Add at least one subject and one topic before generating your first plan."
            )
            return false
        }

        guard availabilityCount > 0 else {
            errorMessage = PathlyL10n.string(
                "error.onboarding.availability_required",
                fallback: "Add at least one availability block so Pathly can plan realistic days."
            )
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

    func nextStep() {
        currentStep = min(currentStep + 1, 3)
    }

    func previousStep() {
        currentStep = max(currentStep - 1, 0)
    }
}
