import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionWorkflowQueueTests {
    @Test func pendingDeliveryUsesOnlyTheExistingSaveQueuesWithoutMovieOrRatingDeletes() async throws {
        let f = try CompletionWorkflowFixture(cloudQueues: true)
        try await f.seed()
        let request = try f.request()
        let result = await f.coordinator.complete(request)
        #expect(result.status == .syncPending)
        let movieEntries = try f.movies.movieDirtyJournal.entriesStrict(groupId: f.group)
        let save = try #require(movieEntries.first)
        #expect(movieEntries.count == 1)
        #expect(save.movieId == f.backlog.id && save.operation == .save && save.isBacklog == false)
        #expect(save.token == request.intent.transferToken)
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        let events = try f.nightJournal.entriesConfirmed(groupId: f.group)
        #expect(events.count == 1)
        #expect(f.movieTransport.batches.isEmpty && f.nightTransport.batches == 0)
        let repeated = await f.coordinator.complete(request)
        #expect(repeated.status == .syncPending)
        #expect(try f.movies.movieDirtyJournal.entriesStrict(groupId: f.group) == movieEntries)
        #expect(try f.nightJournal.entriesConfirmed(groupId: f.group) == events)
        f.movieTransport.online = true
        f.nightProbe.online = true
        await f.movies.cloudSyncCoordinator?.flushNow()
        await f.nights.cloudSyncCoordinator?.flushNow()
        await f.nights.flushPendingPersistence()
        #expect(f.movieTransport.batches.count == 1)
        #expect(f.movieTransport.batches.first?.saves.first?.0.id == f.backlog.id)
        #expect(f.movieTransport.batches.first?.saves.first?.1 == false)
        #expect(f.movieTransport.batches.allSatisfy { $0.deletes.isEmpty && $0.group == f.group })
        #expect(f.nightTransport.activities.isEmpty)
        let acknowledged = await f.coordinator.complete(request)
        #expect(acknowledged.status == .locallyComplete)
        #expect(try f.movies.movieDirtyJournal.entriesStrict(groupId: f.group).isEmpty)
        #expect(try f.nightJournal.entriesConfirmed(groupId: f.group).isEmpty)
        #expect(f.nightTransport.batches == 1)
        await f.cleanup()
    }

    @Test func failedEventOutboxUsesTheExistingDurableSeedAfterRestart() async throws {
        let f = try CompletionWorkflowFixture(cloudQueues: true)
        try await f.seed()
        f.files.failWrite("movie_night_cloud_dirty_journal.json")
        let request = try f.request()
        let result = await f.coordinator.complete(request)
        #expect(result.status == .syncPending)
        #expect(try f.journal.entries()[request.intent.key]?.stage == .finished)
        let snapshot = try await f.local.loadConfirmed()
        #expect(snapshot.pendingCompletionIDs[request.intent.key] == request.intent.id)
        #expect(try f.nightJournal.entriesConfirmed(groupId: f.group).isEmpty)
        await f.restart()
        let restored = try f.nightJournal.entriesConfirmed(groupId: f.group)
        #expect(restored.count == 1)
        let resultAfterRestart = await f.coordinator.complete(try f.request())
        #expect(resultAfterRestart.status == .syncPending)
        #expect(try f.nightJournal.entriesConfirmed(groupId: f.group) == restored)
        #expect(f.movies.movies.filter { $0.id == f.backlog.id }.count == 1)
        await f.cleanup()
    }

    @Test func olderBacklogSaveAckCannotRemoveTheTransferSaveToken() async throws {
        let f = try CompletionWorkflowFixture(cloudQueues: true)
        try await f.seed()
        let queue = try #require(f.movies.cloudSyncCoordinator)
        try queue.queueChanges(saves: [(f.backlog, true)], deleteIDs: [])
        let old = try #require(f.movies.movieDirtyJournal.entriesStrict(groupId: f.group).first)
        let gate = SnapshotBuildTestGate()
        f.movieTransport.gate = gate
        f.movieTransport.online = true
        let upload = Task { await queue.flushNow() }
        try await dataSafetyEventually("Der ursprüngliche Backlog-Save muss in der kontrollierten Zustellung warten.") { gate.isHolding }
        let request = try f.request()
        let result = await f.coordinator.complete(request)
        #expect(result.status == .syncPending)
        #expect(old.token != request.intent.transferToken)
        gate.release()
        await upload.value
        let current = try #require(f.movies.movieDirtyJournal.entriesStrict(groupId: f.group).first)
        #expect(current.token == request.intent.transferToken)
        #expect(current.isBacklog == false && current.operation == .save)
        await queue.flushNow()
        #expect(f.movieTransport.batches.count == 2)
        #expect(f.movieTransport.batches.last?.saves.first?.1 == false)
        #expect(f.movieTransport.batches.allSatisfy { $0.deletes.isEmpty })
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        await f.cleanup()
    }

    @Test func restoredMovieSaveUsesTheDestinationRatingsAfterAnInterruptedRatingCheckpoint() async throws {
        let f = try CompletionWorkflowFixture(cloudQueues: true)
        try await f.seed()
        let request = try f.request()
        f.files.failWrite("movies_backlog.json", occurrence: 2)
        let partial = await f.coordinator.complete(request)
        #expect(partial.status == .recoverableFailure)
        var newer = f.backlog.ratings[0]
        newer.comment = "Neuer vom Rating-ACK bestätigter Text"
        newer.updatedAt = f.control.instant
        let mutation = try RatingMutationFactory.makeUpsert(rating: newer, movieId: f.backlog.id,
            groupId: f.group, now: f.control.instant)
        // The ACK writes watched successfully and then fails the backlog write.
        // Both the old source cache and the older Movie save still contain text.
        f.files.failWrite("movies_backlog.json")
        #expect(throws: (any Error).self) {
            try f.movies.checkpointRatingAcknowledgement(mutation, outcome: .applied(serverRating: newer))
        }
        await f.restart()
        #expect(f.movies.movies.first(where: { $0.id == f.backlog.id })?.ratings == [newer])
        let result = await f.coordinator.complete(try f.request())
        #expect(result.isLocallyComplete)
        #expect(f.movies.movies.first(where: { $0.id == f.backlog.id })?.ratings == [newer])
        #expect(f.movies.backlogMovies.isEmpty)
        await f.cleanup()
    }

    @Test func deferredOldCachesCannotUndoTheMoveOrACompletedNewRating() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        f.persistence.saveMovies([f.watched], groupId: f.group)
        f.persistence.saveBacklogMovies([f.backlog], groupId: f.group)
        let request = try f.request()
        let result = await f.coordinator.complete(request)
        #expect(result.isLocallyComplete)
        var rating = f.backlog.ratings[0]
        rating.comment = "Nach der Übernahme neu bewertet"
        let saved = await f.movies.upsertRating(for: f.backlog.id, rating: rating, context: f.movies.ratingWriteContext)
        #expect(saved == .saved)
        f.persistence.flushPendingWritesForTesting()
        await f.restart()
        #expect(f.movies.backlogMovies.isEmpty)
        #expect(f.movies.movies.first(where: { $0.id == f.backlog.id })?.ratings.first?.comment == rating.comment)
        #expect(f.movies.movies.first(where: { $0.id == f.backlog.id })?.watchedDate == request.intent.completion.watchedDate)
        await f.cleanup()
    }
}
