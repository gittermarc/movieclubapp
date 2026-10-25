import Foundation
@testable import filmfreaks

/// Local readers opt in explicitly. No container, live account or token store is
/// constructed; the counter models acknowledgement of an advanced zone token.
@MainActor
final class PollDomainReadTestReader: MovieNightCloudReading {
    var supportsMovieNightPolls: Bool { true }
    var backfill = MovieNightPollCloudBatch(isFullSnapshot: true)
    var deltaRead: MovieNightPollCloudRead = .complete(.init())
    var fullRead: MovieNightPollCloudRead = .complete(.init(isFullSnapshot: true))
    var events: [MovieNightEvent] = []
    var backfillFailure: Error?
    var backfillGate: SnapshotBuildTestGate?
    private(set) var backfillRequests = 0
    private(set) var deltaRequests = 0
    private(set) var fullRequests = 0
    private(set) var tokenAcknowledgements = 0

    func fetchMovieNightPollBackfill(forGroupId groupId: String) async throws -> MovieNightPollCloudBatch {
        backfillRequests += 1
        let gate = backfillGate
        backfillGate = nil
        await gate?.wait()
        if let backfillFailure { throw backfillFailure }
        return backfill
    }

    func fetchMovieNightChanges(forGroupId groupId: String) async throws -> CloudKitMovieNightStore.MovieNightChanges {
        deltaRequests += 1
        return .init(changedEvents: events, deletedEventIDs: [], changedResponses: [], deletedResponseIDs: [],
            changedActivity: [], deletedActivityIDs: [], changedPresets: [], deletedPresetIDs: [],
            isInitial: false, pollRead: deltaRead, commitToken: { [weak self] in self?.tokenAcknowledgements += 1 })
    }

    func fetchMovieNightSnapshot(forGroupId groupId: String) async throws -> CloudKitMovieNightStore.MovieNightSnapshot {
        fullRequests += 1
        return .init(events: events, responses: [], activity: [], presets: [], pollRead: fullRead)
    }
}

@MainActor
func withPollReadFixture(zoned: Bool = true,
    _ body: (CompletionWorkflowFixture, PollDomainReadTestReader) async throws -> Void) async throws {
    try await withPlanningFixture { f in
        let reader = PollDomainReadTestReader()
        reader.events = [f.event]
        if zoned {
            GroupContextStore.upsert(.init(id: f.group, name: "Isolierter Club", scope: .private,
                zoneName: "group." + f.group, ownerName: "isolated-owner"), defaults: f.resources.defaults)
        }
        let nights = MovieNightStore(useCloud: false, persistence: f.local, defaults: f.resources.defaults,
            cloudReader: reader, contextProvider: { f.movies.ratingWriteContext })
        await nights.initialLoadTask?.value
        nights.activate(context: f.movies.ratingWriteContext)
        f.nights = nights
        try await body(f, reader)
    }
}
