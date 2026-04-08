import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class AnalyticsViewModel {
    var snapshot = AnalyticsSnapshot.empty
    var isLoading = false
    var errorMessage: String?

    private let analyticsService: AnalyticsService

    init(analyticsService: AnalyticsService = AnalyticsService()) {
        self.analyticsService = analyticsService
    }

    func load(in context: ModelContext) {
        isLoading = true
        defer { isLoading = false }

        do {
            snapshot = try analyticsService.snapshot(in: context)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
