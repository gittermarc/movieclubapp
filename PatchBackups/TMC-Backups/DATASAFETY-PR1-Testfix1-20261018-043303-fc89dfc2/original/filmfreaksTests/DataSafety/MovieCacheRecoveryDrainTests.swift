import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieCacheRecoveryDrainTests {
    @Test(arguments: [false, true])
    func abandonedDrainCannotPauseTheResumedRatingWriter(switchGroup: Bool) async throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let movie = Movie(title: "Laufender Upload", year: "2025")
        try fixture.seed(groupID: "a", watched: [movie])
        try fixture.seed(groupID: "b", watched: [])
        let store = fixture.makeStore(groupID: "a")
        let transport = CacheRecoveryHeldMovieWriter()
        let movieWriter = MovieCloudSyncCoordinator(
            cloudStore: transport, debounce: 600, contextProvider: { store.ratingWriteContext },
            beginSync: {}, endSync: {}, networkIsAvailable: { true }, pendingCountDidChange: { _, _ in },
            batchDidSucceed: { _ in }, batchDidFail: { _, _ in }, dirtyJournal: fixture.movieJournal
        )
        let ratingTransport = RatingCoordinatorTestTransport()
        let ratingWriter = RatingCloudSyncCoordinator(
            journal: fixture.ratingJournal, transport: ratingTransport, debounce: 600,
            networkIsAvailable: { true }
        )
        defer { movieWriter.pause(); ratingWriter.pause(); transport.finish() }
        store.cloudSyncCoordinator = movieWriter
        store.ratingSyncCoordinator = ratingWriter
        movieWriter.queueSave(movie: movie, isBacklog: false)
        let upload = Task { await movieWriter.flushNow() }
        await transport.waitForRequest()

        let repair = Task { await store.prepareMovieCacheRecovery() }
        try await ratingCoordinatorEventually { store.isRepairingMovieCache && ratingWriter.isPaused }
        if switchGroup { store.activateGroup(id: "b", name: "B", refresh: false) }
        else { store.cancelMovieCacheRecovery() }
        #expect(!ratingWriter.isPaused)
        transport.finish()
        await upload.value
        await repair.value

        // The abandoned prepare continuation must check its context before
        // entering the next writer's pauseAndDrain operation.
        #expect(!ratingWriter.isPaused)
        #expect(fixture.loader.requestedGroups.isEmpty)
        #expect(fixture.loader.committedGroups.isEmpty)
        let nextRating = fixture.ratingMutation(
            movieID: movie.id, groupID: switchGroup ? "b" : "a", comment: "Nach Abbruch weiterhin synchronisierbar"
        )
        try ratingWriter.enqueue(nextRating)
        await ratingWriter.flushNow()
        #expect(ratingTransport.sent.map(\.id) == [nextRating.id])
    }
}

@MainActor
private final class CacheRecoveryHeldMovieWriter: MovieCloudBatchWriting {
    private var requestStarted = false
    private var requestWaiter: CheckedContinuation<Void, Never>?
    private var completion: CheckedContinuation<Void, Never>?

    func modifyBatch(saveItems: [(Movie, Bool)], deleteIDs: [UUID], groupIdForDeletes: String?) async throws {
        requestStarted = true
        requestWaiter?.resume()
        requestWaiter = nil
        await withCheckedContinuation { completion = $0 }
    }

    func waitForRequest() async {
        guard !requestStarted else { return }
        await withCheckedContinuation { requestWaiter = $0 }
    }

    func finish() {
        completion?.resume()
        completion = nil
        requestWaiter?.resume()
        requestWaiter = nil
    }
}
