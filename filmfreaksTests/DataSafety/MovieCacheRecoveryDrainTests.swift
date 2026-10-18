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
        var uploadFinished = false
        let upload = Task {
            await movieWriter.flushNow()
            uploadFinished = true
        }
        defer { upload.cancel() }
        try await transport.waitForRequest()

        var repairFinished = false
        let repair = Task {
            await store.prepareMovieCacheRecovery()
            repairFinished = true
        }
        defer { repair.cancel() }
        try await dataSafetyEventually("The recovery request did not pause the rating writer.") {
            store.isRepairingMovieCache && ratingWriter.isPaused
        }
        if switchGroup { store.activateGroup(id: "b", name: "B", refresh: false) }
        else { store.cancelMovieCacheRecovery() }
        #expect(!ratingWriter.isPaused)
        transport.finish()
        try await dataSafetyEventually("The recovery drain did not settle after its upload was released.") {
            uploadFinished && repairFinished
        }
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
    private var isReleased = false
    private var completion: CheckedContinuation<Void, any Error>?

    func modifyBatch(saveItems: [(Movie, Bool)], deleteIDs: [UUID], groupIdForDeletes: String?) async throws {
        requestStarted = true
        guard !isReleased else { return }
        try await withTaskCancellationHandler {
            try Task.checkCancellation()
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                if Task.isCancelled {
                    continuation.resume(throwing: CancellationError())
                } else {
                    completion = continuation
                }
            }
        } onCancel: { [weak self] in
            Task { @MainActor [weak self] in self?.cancel() }
        }
    }

    func waitForRequest() async throws {
        try await dataSafetyEventually("The held movie upload did not start before its deadline.") {
            self.requestStarted
        }
    }

    func finish() {
        isReleased = true
        completion?.resume()
        completion = nil
    }

    private func cancel() {
        isReleased = true
        completion?.resume(throwing: CancellationError())
        completion = nil
    }
}
