import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionStoreTests {
    @Test func twoPreparedConcurrentCompletionsHaveOneConfirmedWinnerAndExplicitConflict() async throws {
        let fixture = try CompletionStoreFixture()
        try await fixture.prepare()
        let session = fixture.session()
        let first = try session.prepare(eventID: fixture.event.id, completedAt: CompletionTestData.date,
            watchedDate: CompletionTestData.date)
        let second = try session.prepare(eventID: fixture.event.id, completedAt: CompletionTestData.date,
            watchedDate: CompletionTestData.date)
        let gate = CompletionAsyncGate()
        fixture.nights.persistenceTask = Task { await gate.wait() }
        let firstAction = Task { try await session.commit(first) }
        try await dataSafetyEventually("Der erste Abschluss muss auf seinen Vorgänger warten.") {
            gate.isWaiting && fixture.nights.completionPermits[first.requestID] != nil
        }
        let secondAction = Task { try await session.commit(second) }
        try await dataSafetyEventually("Beide unterschiedlichen Aufträge müssen vor dem ersten Commit erfasst sein.") {
            fixture.nights.completionPermits[second.requestID] != nil
        }
        gate.release()
        let receipt = try await firstAction.value
        await #expect(throws: MovieNightCompletionError.conflict) { _ = try await secondAction.value }
        #expect(receipt.event.completion == first.completion)
        let loaded = try await fixture.local.loadConfirmed()
        #expect(loaded.eventsByGroup[fixture.event.groupId]?.first?.completion == first.completion)
        #expect(try fixture.journal.entriesConfirmed(groupId: fixture.event.groupId).first?.event?.completion == first.completion)
        await fixture.cleanup()
    }

    @Test(arguments: [false, true])
    func confirmedCompletionPreservesAllMovieListsDatesRatingsAndFilesThroughRestartAndACK(withActualMovie: Bool) async throws {
        let fixture = try CompletionStoreFixture()
        try await fixture.prepare()
        let protected = try await CompletionProtectedData.prepare(fixture)
        let beforeMovies = fixture.movies.movies
        let beforeBacklog = fixture.movies.backlogMovies
        let beforeFiles = try fixture.movieFileBytes()
        #expect(!beforeFiles.isEmpty)
        let session = fixture.session()
        let actual = withActualMovie ? fixture.movies.backlogMovies.first.map { MovieNightMovieRef(movie: $0) } : nil
        let request = try session.prepare(eventID: fixture.event.id, completedAt: CompletionTestData.date,
            watchedDate: CompletionTestData.date.addingTimeInterval(-86_400), actualMovie: actual)
        let receipt = try await session.commit(request)
        #expect(receipt.delivery == .queued)
        #expect(receipt.event.completion == request.completion)
        #expect(receipt.event.completion?.actualMovie == actual)
        let queued = try fixture.journal.entriesConfirmed(groupId: fixture.event.groupId)
        let repeated = try await session.commit(request)
        #expect(repeated.event == receipt.event)
        #expect(try fixture.journal.entriesConfirmed(groupId: fixture.event.groupId) == queued)
        let restart = MovieNightStore(useCloud: false, persistence: fixture.local, defaults: fixture.resources.defaults)
        await restart.initialLoadTask?.value
        #expect(restart.eventsByGroup[fixture.event.groupId] == [receipt.event])
        #expect(fixture.movies.movies == beforeMovies)
        #expect(fixture.movies.backlogMovies == beforeBacklog)
        try await protected.verify(fixture)
        #expect(try fixture.movieFileBytes() == beforeFiles)
        fixture.probe.online = true
        await fixture.nights.cloudSyncCoordinator?.flushNow()
        await fixture.nights.flushPendingPersistence()
        let persisted = try await fixture.local.loadConfirmed()
        #expect(persisted.pendingCompletionIDs.isEmpty)
        #expect(fixture.probe.acknowledged == [receipt.event])
        #expect(try fixture.movieFileBytes() == beforeFiles)
        #expect(fixture.movies.movies == beforeMovies)
        #expect(fixture.movies.backlogMovies == beforeBacklog)
        try await protected.verify(fixture)
        await restart.flushPendingPersistence()
        await fixture.cleanup()
    }

    @Test(arguments: ["profile", "group", "event", "local-default"])
    func roundTripsNeverRestoreOriginalRequestRights(kind: String) async throws {
        let fixture = try CompletionStoreFixture()
        try await fixture.prepare()
        let session = fixture.session()
        let request = try session.prepare(eventID: fixture.event.id, completedAt: CompletionTestData.date,
            watchedDate: CompletionTestData.date)
        let before = try await fixture.local.loadConfirmed()
        let gate = CompletionAsyncGate()
        fixture.nights.persistenceTask = Task { await gate.wait() }
        let action = Task { try await session.commit(request) }
        try await dataSafetyEventually("Der Abschluss muss vor dem IO auf den älteren Snapshot warten.") {
            gate.isWaiting && fixture.nights.completionPermits[request.requestID] != nil
        }
        switch kind {
        case "profile":
            fixture.users.selectedUser = fixture.namesake
            fixture.users.selectedUser = fixture.member
        case "group":
            fixture.activate("completion-other")
            fixture.activate(fixture.event.groupId)
        case "local-default":
            fixture.activate(nil)
            fixture.activate("default")
            fixture.activate(fixture.event.groupId)
        default:
            var otherRevision = fixture.event
            otherRevision.note = "Andere Revision"
            fixture.nights.eventsByGroup[fixture.event.groupId] = [otherRevision]
            fixture.nights.eventsByGroup[fixture.event.groupId] = [fixture.event]
        }
        gate.release()
        await #expect(throws: MovieNightCompletionError.superseded) { _ = try await action.value }
        let after = try await fixture.local.loadConfirmed()
        #expect(after.eventsByGroup == before.eventsByGroup)
        #expect(after.pendingCompletionIDs.isEmpty)
        #expect(try fixture.journal.entriesConfirmed(groupId: fixture.event.groupId).isEmpty)
        #expect(fixture.transport.batches == 0)
        await fixture.cleanup()
    }

    @Test func journalFailureStillHasDurableLocalReceiptAndRestartRebuildsExistingQueue() async throws {
        let files = CompletionFaultFiles()
        files.setMode(.failWrites)
        let fixture = try CompletionStoreFixture(journalAccess: files.access)
        try await fixture.prepare()
        let session = fixture.session()
        let request = try session.prepare(eventID: fixture.event.id, completedAt: CompletionTestData.date,
            watchedDate: CompletionTestData.date)
        let receipt = try await session.commit(request)
        if case .pendingRetry = receipt.delivery {} else { Issue.record("Ein fehlgeschlagenes Journal darf keinen Queued-/Cloud-Erfolg melden.") }
        let disk = try await fixture.local.loadConfirmed()
        #expect(disk.pendingCompletionIDs[request.completion.storageKey] == request.completion.completionID)
        #expect(fixture.probe.acknowledged.isEmpty)
        let restartProbe = CompletionSyncProbe()
        restartProbe.online = false
        let journal = MovieNightCloudDirtyJournal(rootURL: fixture.resources.rootURL)
        let restart = MovieNightStore(useCloud: false, persistence: fixture.local, defaults: fixture.resources.defaults)
        restart.cloudSyncCoordinator = restartProbe.coordinator(transport: fixture.transport, journal: journal,
            onACK: { [weak restart] in restart?.acknowledgeCompletion($0) })
        restart.cloudSyncCoordinator?.restorePendingChangesFromJournal()
        await restart.initialLoadTask?.value
        #expect(try journal.entriesConfirmed(groupId: fixture.event.groupId).first?.event == receipt.event)
        restartProbe.online = true
        await restart.cloudSyncCoordinator?.flushNow()
        await restart.flushPendingPersistence()
        let acknowledged = try await fixture.local.loadConfirmed()
        #expect(acknowledged.pendingCompletionIDs.isEmpty)
        #expect(acknowledged.eventsByGroup[fixture.event.groupId] == [receipt.event])
        #expect(try journal.entriesConfirmed(groupId: fixture.event.groupId).isEmpty)
        await fixture.cleanup()
    }
}
