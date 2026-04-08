import Foundation
import Observation

@Observable
final class PathlyAppState {
    var forceOnboarding = false
    var selectedTab = 0
}
