import Foundation

@MainActor
protocol MovieNightCloudReading {
    var supportsMovieNightPolls: Bool { get }
    func fetchMovieNightChanges(forGroupId groupId: String) async throws -> CloudKitMovieNightStore.MovieNightChanges
    func fetchMovieNightSnapshot(forGroupId groupId: String) async throws -> CloudKitMovieNightStore.MovieNightSnapshot
    func fetchMovieNightPollBackfill(forGroupId groupId: String) async throws -> MovieNightPollCloudBatch
}

extension MovieNightCloudReading {
    var supportsMovieNightPolls: Bool { false }
    func fetchMovieNightPollBackfill(forGroupId groupId: String) async throws -> MovieNightPollCloudBatch {
        throw MovieNightPollCloudProblem.unavailable
    }
}

extension CloudKitMovieNightStore: MovieNightCloudReading {
    var supportsMovieNightPolls: Bool { true }
}

nonisolated struct MovieNightRefreshKey: Equatable, Sendable {
    let groupId: String
    let context: MovieRatingWriteContext?
    let activationRevision: UUID
    let sessionID: UUID
    let routingRevision: UUID
    let isAppOwned: Bool
}

nonisolated struct MovieNightRefreshReceipt: Sendable {
    let key: MovieNightRefreshKey
    let result: DomainRefreshResult

    func satisfies(_ requested: MovieNightRefreshKey) -> Bool {
        if key == requested { return true }
        return result == .succeeded && key.groupId == requested.groupId && key.context == requested.context &&
            key.activationRevision == requested.activationRevision && key.sessionID == requested.sessionID &&
            key.routingRevision == requested.routingRevision
    }
}
