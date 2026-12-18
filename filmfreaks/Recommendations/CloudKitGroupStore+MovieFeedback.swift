import Foundation

extension CloudKitGroupStore {
    /// Both delete and leave enter here after the fresh account and root check.
    /// The injected operation lets an isolated test drive the same lifetime.
    func performGroupRemoval(groupID: String, ticket: GroupDiscoveryTicket,
                             remove: @MainActor () async throws -> Void) async throws {
        try requireCurrentGroupAccess(ticket)
        let feedback = movieFeedback
        let reserved = try await feedback?.prepare(groupID: groupID) == true
        do {
            try requireCurrentGroupAccess(ticket)
            try await remove()
        } catch {
            if reserved { await feedback?.cancel(groupID: groupID) }
            try requireCurrentGroupAccess(ticket)
            throw error
        }

        // The reservation already prevents reads, including after process death.
        // Never skip recording a confirmed end because a task was cancelled
        // or another window invalidated the subsequent routing publication.
        if isCurrent(ticket) {
            launchSelectionAccessDidEnd?(groupID)
            reminderAccessDidEnd?(groupID)
        }
        if reserved { await feedback?.confirm(groupID: groupID) }
        try requireCurrentGroupAccess(ticket)
    }
}
