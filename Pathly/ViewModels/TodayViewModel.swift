import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class TodayViewModel {
    var isRefreshing = false
    var errorMessage: String?

    private let planningEngine: PlanningEngine
    private let taskActionService: StudyTaskActionService

    init(
        planningEngine: PlanningEngine = PlanningEngine(),
        taskActionService: StudyTaskActionService = StudyTaskActionService()
    ) {
        self.planningEngine = planningEngine
        self.taskActionService = taskActionService
    }

    func refreshPlan(in context: ModelContext) {
        isRefreshing = true
        defer { isRefreshing = false }

        do {
            _ = try planningEngine.regeneratePlan(in: context)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func complete(task: StudyTask, actualMinutes: Int? = nil, in context: ModelContext) {
        do {
            try taskActionService.complete(task: task, actualMinutes: actualMinutes, in: context)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func partial(task: StudyTask, actualMinutes: Int, in context: ModelContext) {
        do {
            try taskActionService.partial(task: task, actualMinutes: actualMinutes, in: context)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func skip(task: StudyTask, in context: ModelContext) {
        do {
            try taskActionService.skip(task: task, in: context)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
