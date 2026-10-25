import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollPersistenceFailureTests {
    @Test func failedWriteHasNoReceiptAndFailedReadBackResumesExactlyOneReceipt() async throws {
        let resources = DataSafetyResources(component: "poll-local-faults")
        defer { try? resources.dispose() }
        let files = CompletionWorkflowFaultAccess()
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL, fileAccess: files.nightAccess)
        let poll = try PollSyncTestSupport.poll(group: "faults", actor: UUID())
        let create = PollSyncTestSupport.record(poll)
        files.failWrite("movieNights.json")
        await #expect(throws: CompletionWorkflowFaultAccess.Fault.write) {
            _ = try await PollPersistenceTestSupport.commit(create, to: local)
        }
        let afterWriteFailure = try await local.loadConfirmed()
        #expect(afterWriteFailure.pollRecords.isEmpty)
        files.failWrite("movieNights.json", readBack: true)
        await #expect(throws: CompletionWorkflowFaultAccess.Fault.readBack) {
            _ = try await PollPersistenceTestSupport.commit(create, to: local)
        }
        let repeated = try await PollPersistenceTestSupport.commit(create, to: local)
        #expect(repeated.record?.id == create.id)
        #expect(repeated.snapshot.pollRecords.count == 1)
        #expect(repeated.snapshot.pollsByGroup[poll.groupId] == [poll])
        #expect(repeated.snapshot.activityByGroup.isEmpty)
    }

    @Test func invalidatedPermitAndCorruptSnapshotNeverReturnAnEmptySuccess() async throws {
        let resources = DataSafetyResources(component: "poll-local-corruption")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let poll = try PollSyncTestSupport.poll(group: "faults", actor: UUID())
        let create = PollSyncTestSupport.record(poll)
        let permit = MovieNightCompletionPermit()
        permit.invalidate()
        await #expect(throws: MovieNightCompletionError.superseded) {
            _ = try await PollPersistenceTestSupport.commit(create, to: local, permit: permit)
        }
        let url = await local.fileURLForTesting()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let broken = Data("broken snapshot".utf8)
        try broken.write(to: url)
        await #expect(throws: (any Error).self) {
            _ = try await PollPersistenceTestSupport.commit(create, to: local)
        }
        let bytes = try Data(contentsOf: url)
        #expect(bytes == broken)
    }

    @Test func pollCommitsPreserveCompletedEventPayloadAndRecoverySeedExactly() async throws {
        let resources = DataSafetyResources(component: "poll-completion-preservation")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        var event = CompletionTestData.event()
        let raw = " {\"schemaVersion\":991,\"opaque\":[1,2,3]} "
        event.completionPayload = MovieNightCompletionPayload(cloudString: raw)
        var snapshot = CompletionTestData.snapshot([event])
        let completionID = UUID()
        snapshot.pendingCompletionIDs["existing-completion"] = completionID
        // A completion seed is owned by the explicit completion writer.
        try await local.writeVerified(snapshot)
        let poll = try PollSyncTestSupport.poll(group: event.groupId, actor: event.proposerUserId)
        _ = try await PollPersistenceTestSupport.commit(PollSyncTestSupport.record(poll), to: local)
        let after = try await local.loadConfirmed()
        #expect(after.eventsByGroup[event.groupId]?.first?.completionPayload?.cloudString == raw)
        #expect(after.pendingCompletionIDs["existing-completion"] == completionID)
        #expect(after.responsesByGroup == snapshot.responsesByGroup)
        #expect(after.activityByGroup == snapshot.activityByGroup)
    }
}
