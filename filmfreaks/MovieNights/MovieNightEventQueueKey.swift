import Foundation

/// The same UUID can exist in different group zones. Queue/ACK identity must
/// include the group without changing either CloudKit record names or journals.
nonisolated struct MovieNightEventQueueKey: Hashable, Sendable {
    let groupId: String
    let eventId: UUID
}
