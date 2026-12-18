import Foundation

/// Callbacks keep this in memory. Only the group and member in scope go to disk.
nonisolated struct MovieFeedbackContext: Equatable, Sendable {
    let scope: MovieFeedbackScope
    let writeContext: MovieRatingWriteContext
    let memberActivationID: UUID
    let profileActivationID: UUID

    @MainActor
    static func capture(movies: MovieStore, users: UserStore, generation: UUID) -> Self? {
        let writeContext = movies.ratingWriteContext
        guard users.activeRefreshContext == writeContext,
              MovieFeedbackScope.canonical(users.currentGroupId)
                == MovieFeedbackScope.canonical(writeContext.groupId),
              let id = users.selectedUser?.id,
              users.users.lazy.filter({ $0.id == id }).prefix(2).count == 1 else { return nil }
        return Self(scope: MovieFeedbackScope(groupID: writeContext.groupId, memberID: id),
                    writeContext: writeContext, memberActivationID: users.groupActivationID,
                    profileActivationID: generation)
    }
}

/// A missing snapshot means there is no confirmed answer for this activation.
/// A loaded snapshot additionally distinguishes a missing file from a saved empty list.
nonisolated struct MovieFeedbackState: Equatable, Sendable {
    nonisolated enum Phase: Equatable, Sendable {
        case inactive
        case loading
        case ready
        case writing
        case failed(MovieFeedbackError)
    }

    let context: MovieFeedbackContext?
    let snapshot: MovieFeedbackSnapshot?
    let phase: Phase
    let revision = UUID()

    var isLoading: Bool { phase == .loading }
    var isWriting: Bool { phase == .writing }
    var error: MovieFeedbackError? {
        guard case .failed(let issue) = phase else { return nil }
        return issue
    }
}
