import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AcceptanceRecoveryTests {
    @Test func anOfflineRestartResumesTheConfirmedMovieJournalBoundaryWithoutAnotherTransfer() async throws {
        let f = try AcceptanceJourneyFixture(cloudQueues: true)
        let event = try await f.makePlannedEvent()
        f.clock.now = event.proposedStart.addingTimeInterval(7_200)
        let request = try f.request(event: event)
        let originalActivation = f.movies.ratingWriteContext.activationID
        f.control.stopAfter = .movieProgress
        let interrupted = await f.coordinator.complete(request)
        #expect(interrupted.status == .recoverableFailure)
        #expect(interrupted.boundary == .movieProgress)

        // These reads inspect the confirmed files before any new stores exist.
        let diskJournal = MovieNightCompletionWorkflowJournal(rootURL: f.resources.rootURL, fileAccess: f.files)
        let accepted = try #require(diskJournal.entries()[request.intent.key])
        #expect(accepted.stage == .movieCommitted)
        #expect(accepted.id == request.intent.id)
        #expect(accepted.transferToken == request.intent.transferToken)
        #expect(try f.persistence.loadBacklogMoviesStrict(groupId: f.group).isEmpty)
        #expect(try f.persistence.loadMoviesStrict(groupId: f.group).filter { $0.id == f.backlog.id }.count == 1)
        let beforeEvent = try await f.local.loadConfirmed()
        #expect(beforeEvent.eventsByGroup[f.group]?.first { $0.id == event.id }?.completion == nil)
        let movieOutbox = try f.movies.movieDirtyJournal.entriesStrict(groupId: f.group)
        #expect(movieOutbox.count == 1)
        #expect(movieOutbox.first?.token == accepted.transferToken)
        #expect(movieOutbox.first?.operation == .save)
        #expect(movieOutbox.first?.isBacklog == false)
        #expect(f.movieTransport.batches.isEmpty)
        #expect(f.nightTransport.batches == 0)

        await f.restart()
        #expect(f.movies.ratingWriteContext.activationID != originalActivation)
        #expect(f.users.selectedUser?.id == f.member.id)
        let loadedEvent = try #require(f.nights.events(for: f.group).first { $0.id == event.id })
        let retry = try f.request(event: loadedEvent)
        #expect(retry.intent.id == accepted.id)
        #expect(retry.intent.transferToken == accepted.transferToken)
        #expect(retry.intent.originalActivationID == originalActivation)
        let pending = await f.coordinator.complete(retry)
        #expect(pending.status == .syncPending)
        #expect(pending.operationID == accepted.id)
        #expect(try f.movies.movieDirtyJournal.entriesStrict(groupId: f.group) == movieOutbox)
        let nightOutbox = try f.nightJournal.entriesConfirmed(groupId: f.group)
        #expect(!nightOutbox.isEmpty)
        #expect(await f.coordinator.complete(retry) == pending)
        #expect(try f.nightJournal.entriesConfirmed(groupId: f.group) == nightOutbox)

        await f.restart()
        let completedEvent = try #require(f.nights.events(for: f.group).first { $0.id == event.id })
        #expect(completedEvent.completion == accepted.completion)
        #expect(f.movies.movies.filter { $0.id == f.backlog.id }.count == 1)
        #expect(f.movies.backlogMovies.isEmpty)
        #expect(try f.movies.movieDirtyJournal.entriesStrict(groupId: f.group) == movieOutbox)
        #expect(try f.journal.entries()[accepted.key]?.stage == .finished)

        // Only these injected local writers become online; no live cloud is used.
        f.movieTransport.online = true
        f.nightProbe.online = true
        await f.movies.cloudSyncCoordinator?.flushNow()
        await f.nights.cloudSyncCoordinator?.flushNow()
        await f.nights.flushPendingPersistence()
        let finalRequest = try f.request(event: completedEvent)
        let delivered = await f.coordinator.complete(finalRequest)
        #expect(delivered.status == .locallyComplete)
        #expect(delivered.operationID == accepted.id)
        #expect(try f.movies.movieDirtyJournal.entriesStrict(groupId: f.group).isEmpty)
        #expect(try f.nightJournal.entriesConfirmed(groupId: f.group).isEmpty)
        #expect(f.movieTransport.batches.count == 1)
        #expect(f.movieTransport.batches.allSatisfy { $0.deletes.isEmpty && $0.group == f.group })
        #expect(f.movieTransport.batches.first?.saves.map { $0.0.id } == [f.backlog.id])
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        await f.cleanup()
    }
}
