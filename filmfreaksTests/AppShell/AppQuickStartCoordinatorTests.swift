import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppQuickStartCoordinatorTests {
    @Test func onlyOneWindowCoordinatesTheExistingFirstLaunchGuide() {
        let coordinator = AppQuickStartCoordinator()
        let first = UUID()
        let second = UUID()
        #expect(coordinator.claim(windowID: first, hasSeenQuickStart: false))
        #expect(!coordinator.claim(windowID: second, hasSeenQuickStart: false))
        coordinator.release(windowID: second)
        #expect(coordinator.owner == first)
        coordinator.release(windowID: first)
        #expect(coordinator.claim(windowID: second, hasSeenQuickStart: false))
    }

    @Test func completedGuideDoesNotClaimAnyWindow() {
        let coordinator = AppQuickStartCoordinator()
        #expect(!coordinator.claim(windowID: UUID(), hasSeenQuickStart: true))
        #expect(coordinator.owner == nil)
    }
}
