import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionCancellationTests {
    @Test func cancellingQueuedCompletionRetiresItsDiskPermit() async throws {
        let fixture = try CompletionStoreFixture()
        try await fixture.prepare()
        let session = fixture.session()
        let request = try session.prepare(eventID: fixture.event.id, completedAt: CompletionTestData.date,
            watchedDate: CompletionTestData.date)
        let before = try await fixture.local.loadConfirmed()
        let gate = CompletionAsyncGate()
        fixture.nights.persistenceTask = Task { await gate.wait() }
        let action = Task { try await session.commit(request) }
        try await dataSafetyEventually("Der Abschluss muss vor der Schreibgrenze auf den Vorgänger warten.") {
            gate.isWaiting && fixture.nights.completionPermits[request.requestID] != nil
        }
        action.cancel()
        gate.release()
        await #expect(throws: MovieNightCompletionError.superseded) { _ = try await action.value }
        let after = try await fixture.local.loadConfirmed()
        #expect(after.eventsByGroup == before.eventsByGroup)
        #expect(after.pendingCompletionIDs.isEmpty)
        #expect(try fixture.journal.entriesConfirmed(groupId: fixture.event.groupId).isEmpty)
        await fixture.cleanup()
    }
}
