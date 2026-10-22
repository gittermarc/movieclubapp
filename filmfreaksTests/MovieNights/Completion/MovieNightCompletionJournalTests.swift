import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionJournalTests {
    @Test func restoreAndStaleACKKeepLatestCompletionTokenUntilActualUpload() async throws {
        let resources = DataSafetyResources(component: "completion-journal-ack")
        defer { try? resources.dispose() }
        let journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let transport = CompletionBatchTransport()
        let probe = CompletionSyncProbe()
        let coordinator = probe.coordinator(transport: transport, journal: journal)
        let event = CompletionTestData.event()
        #expect(coordinator.queueEventSave(event, groupId: event.groupId))
        let gate = CompletionAsyncGate()
        transport.gateAfterSave = gate
        let oldFlush = Task { await coordinator.flushNow() }
        try await dataSafetyEventually("Der alte Filmabendauftrag muss kontrolliert auf sein ACK warten.") { gate.isWaiting }
        let completed = try CompletionTestData.completed(event)
        #expect(coordinator.queueEventSave(completed, groupId: event.groupId))
        let pending = try #require(journal.entriesConfirmed(groupId: event.groupId).first)
        gate.release()
        await oldFlush.value
        #expect(try journal.entriesConfirmed(groupId: event.groupId) == [pending])
        #expect(probe.acknowledged.isEmpty)
        #expect(probe.succeeded.isEmpty)
        let restoredProbe = CompletionSyncProbe()
        let restored = restoredProbe.coordinator(transport: transport, journal:
            MovieNightCloudDirtyJournal(rootURL: resources.rootURL))
        restored.restorePendingChangesFromJournal()
        #expect(restoredProbe.pending[event.groupId] == 1)
        #expect(try journal.entriesConfirmed(groupId: event.groupId).first?.token == pending.token)
        await restored.flushNow()
        #expect(try journal.entriesConfirmed(groupId: event.groupId).isEmpty)
        #expect(restoredProbe.acknowledged == [completed])
        #expect(restoredProbe.pending[event.groupId] == 0)
        #expect(restoredProbe.succeeded == [event.groupId])
    }

    @Test func retryKeepsPayloadAndConflictHasNoACKOrSuccess() async throws {
        let resources = DataSafetyResources(component: "completion-journal-retry")
        defer { try? resources.dispose() }
        let journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let transport = CompletionBatchTransport()
        let probe = CompletionSyncProbe()
        let coordinator = probe.coordinator(transport: transport, journal: journal)
        let event = CompletionTestData.event()
        let completed = try CompletionTestData.completed(event)
        #expect(coordinator.queueEventSave(completed, groupId: event.groupId))
        let original = try journal.entriesConfirmed(groupId: event.groupId)
        transport.failure = URLError(.notConnectedToInternet)
        await coordinator.flushNow()
        #expect(try journal.entriesConfirmed(groupId: event.groupId) == original)
        #expect(probe.acknowledged.isEmpty)
        #expect(probe.succeeded.isEmpty)
        transport.failure = nil
        let access = CompletionRecordFake()
        try access.install(CompletionTestData.completed(event))
        transport.records[.init(groupId: event.groupId, eventId: event.id)] = access
        await coordinator.flushNow()
        #expect(try journal.entriesConfirmed(groupId: event.groupId) == original)
        #expect(probe.acknowledged.isEmpty)
        #expect(probe.succeeded.isEmpty)
        #expect(probe.failed.count == 2)
        #expect(probe.pending[event.groupId] == 1)
        let calls = transport.batches
        await coordinator.flushNow()
        #expect(transport.batches == calls) // No automatic permanent-conflict loop.
    }

    @Test func journalFaultsAndCompetingLocalSaveCannotReplaceStoredIntent() throws {
        let resources = DataSafetyResources(component: "completion-journal-io")
        defer { try? resources.dispose() }
        let files = CompletionFaultFiles()
        let journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL, fileAccess: files.access)
        let event = CompletionTestData.event()
        let completed = try CompletionTestData.completed(event)
        let entry = try journal.recordEventSaveConfirmed(completed, groupId: event.groupId)
        #expect(throws: MovieNightCompletionError.conflict) {
            try journal.recordEventSaveConfirmed(CompletionTestData.completed(event), groupId: event.groupId)
        }
        #expect(try journal.entriesConfirmed(groupId: event.groupId) == [entry])
        files.setMode(.failReads)
        #expect(throws: CompletionFaultFiles.Failure.read) { _ = try journal.entriesConfirmed(groupId: event.groupId) }
        #expect(throws: CompletionFaultFiles.Failure.read) { try journal.recordEventSaveConfirmed(event, groupId: event.groupId) }
        files.setMode(.failWrites)
        #expect(throws: CompletionFaultFiles.Failure.write) {
            try journal.removeConfirmed(recordType: .event, recordId: event.id.uuidString,
                matchingToken: entry.token, groupId: event.groupId)
        }
        files.setMode(.normal)
        #expect(try journal.entriesConfirmed(groupId: event.groupId) == [entry])
    }
}
