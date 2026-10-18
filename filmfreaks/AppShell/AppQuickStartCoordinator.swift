import Combine
import Foundation

/// Only one window presents the existing first-launch guide at a time.
@MainActor
final class AppQuickStartCoordinator: ObservableObject {
    static let shared = AppQuickStartCoordinator()
    @Published private(set) var owner: UUID?

    func claim(windowID: UUID, hasSeenQuickStart: Bool) -> Bool {
        guard !hasSeenQuickStart, owner == nil || owner == windowID else { return false }
        owner = windowID
        return true
    }

    func release(windowID: UUID) {
        guard owner == windowID else { return }
        owner = nil
    }
}
