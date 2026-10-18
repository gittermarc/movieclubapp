import Foundation

/// Completion needs positive evidence for every watched contribution. A zero
/// missing count alone also includes ambiguous/unavailable identities.
nonisolated enum ClubHomePersonalRatingsState: Equatable, Sendable {
    case unavailable, loading, empty, missing, current, incomplete

    static func project(_ input: ClubHomeSnapshotInput, missingCount: Int) -> Self {
        guard input.context.hasPersonalContext, input.sourceState.isCollectionAvailable else {
            return .unavailable
        }
        if input.movies.isEmpty {
            if input.sourceState.isLoading { return .loading }
            return input.sourceState.refreshMessage == nil ? .empty : .incomplete
        }
        if missingCount > 0 { return .missing }
        guard !input.sourceState.isLoading, input.sourceState.refreshMessage == nil,
              input.movies.allSatisfy({ input.context.personalRatingContext.status(in: $0) == .submitted }) else {
            return .incomplete
        }
        return .current
    }
}
