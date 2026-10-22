import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionWorkflowRecoveryTests {
    @Test(arguments: ["movies_watched.json", "movies_backlog.json"])
    func movieCacheReadBackFailuresAreNotLocalSuccess(file: String) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let request = try f.request()
        f.files.failWrite(file, occurrence: 2, readBack: true)
        let failed = await f.coordinator.complete(request)
        #expect(failed.status == .recoverableFailure && failed.boundary == .movie)
        #expect(f.nights.events(for: f.group).first?.completion == nil)
        #expect(try f.journal.entries()[request.intent.key]?.stage == .accepted)
        await f.restart()
        let resumed = await f.coordinator.complete(try f.request())
        #expect(resumed.isLocallyComplete)
        #expect(f.movies.backlogMovies.isEmpty)
        #expect(f.movies.movies.filter { $0.id == f.backlog.id }.count == 1)
        await f.cleanup()
    }

    @Test(arguments: ["edit", "delete"])
    func localOnlyEditsAndDeletesSupersedeAnInterruptedTransferSave(kind: String) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        f.files.failWrite("movies_backlog.json", occurrence: 2)
        let request = try f.request()
        let failed = await f.coordinator.complete(request)
        #expect(failed.status == .recoverableFailure)
        let index = try #require(f.movies.movies.firstIndex(where: { $0.id == f.backlog.id }))
        if kind == "edit" { f.movies.movies[index].watchedLocation = "Danach ausdrücklich geänderter Ort" }
        else { f.movies.movies.remove(at: index) }
        let latest = f.movies.movies
        let superseding = try #require(f.movies.movieDirtyJournal.entriesStrict(groupId: f.group).first)
        #expect(superseding.token != request.intent.transferToken)
        #expect(superseding.operation == (kind == "edit" ? .save : .delete))
        f.persistence.flushPendingWritesForTesting()
        await f.restart()
        #expect(f.movies.movies == latest)
        await f.coordinator.resumePending(context: f.movies.ratingWriteContext)
        #expect(f.coordinator.outcomes[request.intent.key]?.status == .conflict)
        #expect(f.movies.movies == latest)
        #expect(f.nights.events(for: f.group).first?.completion == nil)
        #expect(try f.journal.entries()[request.intent.key]?.pauseReason != nil)
        await f.cleanup()
    }

    @Test func automaticRecoveryNeverClosesAnEditorForAnAlreadyFinishedWorkflow() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let request = try f.request()
        let result = await f.coordinator.complete(request)
        #expect(result.isLocallyComplete)
        let host = AppRatingHandoffCoordinator()
        let id = UUID()
        var checkpointCalls = 0
        host.register(id: id, close: { checkpointCalls += 1; return false }, dismiss: {})
        f.handoffs.register(windowID: UUID(), coordinator: host)
        await f.coordinator.resumePending(context: f.movies.ratingWriteContext)
        #expect(checkpointCalls == 0)
        #expect(host.activeSessionID == id)
        #expect(!host.hasPendingRequest)
        #expect(try f.journal.entries()[request.intent.key]?.stage == .finished)
        await f.cleanup()
    }

    @Test func cancellingTheInitiatingTaskBeforeAcceptanceCancelsOnlyItsHeldAction() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let host = AppRatingHandoffCoordinator()
        let id = UUID()
        host.register(id: id, close: { false }, dismiss: {})
        f.handoffs.register(windowID: UUID(), coordinator: host)
        let request = try f.request()
        let action = Task { await f.coordinator.complete(request) }
        try await dataSafetyEventually("Der Originalcheckpoint muss auf eine Benutzerentscheidung warten.") { host.checkpointFailed }
        action.cancel()
        let result = await action.value
        #expect(result.status == .invalidAction)
        #expect(try f.journal.entries().isEmpty)
        #expect(host.activeSessionID == id)
        #expect(f.movies.backlogMovies == [f.backlog])
        await f.cleanup()
    }

    @Test func anAcknowledgedOriginalBacklogSaveDoesNotMakeAnUnchangedSourceAConflict() async throws {
        let f = try CompletionWorkflowFixture(cloudQueues: true)
        try await f.seed()
        let queue = try #require(f.movies.cloudSyncCoordinator)
        try queue.queueChanges(saves: [(f.backlog, true)], deleteIDs: [])
        let request = try f.request()
        #expect(request.intent.moviePlan.sourceJournalToken != nil)
        f.movieTransport.online = true
        await queue.flushNow()
        #expect(try f.movies.movieDirtyJournal.entriesStrict(groupId: f.group).isEmpty)
        let result = await f.coordinator.complete(request)
        #expect(result.isLocallyComplete)
        #expect(f.movies.backlogMovies.isEmpty)
        #expect(f.nights.events(for: f.group).first?.completion == request.intent.completion)
        await f.cleanup()
    }

    @Test(arguments: ["profile", "members", "access"])
    func recoveryCannotAdoptNewRightsWhileWaitingForInitialLoads(kind: String) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        f.control.stopAfter = .intent
        let request = try f.request()
        _ = await f.coordinator.complete(request)
        let before = f.coordinator.outcomes[request.intent.key]
        let gate = SnapshotBuildTestGate()
        f.nights.initialLoadTask = Task { await gate.wait() }
        let context = f.movies.ratingWriteContext
        let authorizationReads = f.control.authorizationReads
        let recovery = Task { await f.coordinator.resumePending(context: context) }
        try await dataSafetyEventually("Der ursprüngliche Wiederanlauf muss selbst vor dem lokalen Load warten.") {
            gate.isHolding && f.control.authorizationReads > authorizationReads
        }
        if kind == "profile" {
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
        } else if kind == "members" {
            f.users.users = [f.namesake]
            f.users.users = [f.member, f.namesake]
        } else {
            f.control.ticket = .init(requestID: UUID(), runtimeID: UUID(), contextRevision: UUID())
        }
        gate.release()
        await recovery.value
        #expect(f.movies.backlogMovies == [f.backlog])
        #expect(f.nights.events(for: f.group).first?.completion == nil)
        #expect(f.coordinator.outcomes[request.intent.key] == before)
        #expect(try f.journal.entries()[request.intent.key]?.stage == .accepted)
        await f.cleanup()
    }
}
