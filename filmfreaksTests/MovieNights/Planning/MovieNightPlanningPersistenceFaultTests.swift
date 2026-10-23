import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningPersistenceFaultTests {
    @Test func writeFailureHasNoAcceptanceAndReadBackFailureHasOneRecoverableReceipt() async throws {
        let resources = DataSafetyResources(component: "planning-io-faults")
        defer { try? resources.dispose() }
        let files = CompletionWorkflowFaultAccess()
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL, fileAccess: files.nightAccess)
        let event = CompletionTestData.event()
        try await local.commitSnapshot(CompletionTestData.snapshot([event]))
        let command = MovieNightEventChange(baseline: event, note: .set("Dauerhaft"))
        files.failWrite("movieNights.json")
        await #expect(throws: CompletionWorkflowFaultAccess.Fault.write) {
            _ = try await PlanningTestSupport.commit(.change(command), to: local, actor: event.proposerUserId)
        }
        let snapshotAfterWriteFailure = try await local.loadConfirmed()
        #expect(snapshotAfterWriteFailure.planningRecords.isEmpty)
        files.failWrite("movieNights.json", readBack: true)
        await #expect(throws: CompletionWorkflowFaultAccess.Fault.readBack) {
            _ = try await PlanningTestSupport.commit(.change(command), to: local, actor: event.proposerUserId)
        }
        let repeated = try await PlanningTestSupport.commit(.change(command), to: local, actor: event.proposerUserId)
        #expect(repeated.record?.id == command.operationID)
        #expect(repeated.snapshot.planningRecords.count == 1)
        #expect(repeated.snapshot.activityByGroup[event.groupId]?.count == 1)
    }

    @Test func corruptSnapshotAndUnknownReceiptVersionAreNeverReplacedByAnEmptySuccess() async throws {
        let resources = DataSafetyResources(component: "planning-corruption")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        try await local.commitSnapshot(CompletionTestData.snapshot([event]))
        let command = MovieNightEventChange(baseline: event, note: .set("Bestand"))
        _ = try await PlanningTestSupport.commit(.change(command), to: local, actor: event.proposerUserId)
        let url = await local.fileURLForTesting()
        let snapshotBytes = try Data(contentsOf: url)
        let decodedSnapshot = try JSONSerialization.jsonObject(with: snapshotBytes) as? [String: Any]
        var json = try #require(decodedSnapshot)
        var records = try #require(json["planningRecords"] as? [[String: Any]])
        records[0]["schemaVersion"] = 77
        json["planningRecords"] = records
        let future = try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
        try future.write(to: url)
        await #expect(throws: (any Error).self) { _ = try await local.loadConfirmed() }
        await #expect(throws: (any Error).self) { try await local.commitSnapshot(.empty()) }
        let bytesAfterVersionRejection = try Data(contentsOf: url)
        #expect(bytesAfterVersionRejection == future)
        let corrupt = Data("broken snapshot".utf8)
        try corrupt.write(to: url)
        await #expect(throws: (any Error).self) {
            _ = try await PlanningTestSupport.commit(.change(command), to: local, actor: event.proposerUserId)
        }
        let bytesAfterCorruptionRejection = try Data(contentsOf: url)
        #expect(bytesAfterCorruptionRejection == corrupt)
    }

    @Test func completedAndOpaqueCompletionPayloadsSurviveRejectedPlanningExactly() async throws {
        let resources = DataSafetyResources(component: "planning-completion-lock")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let completed = try CompletionTestData.completed(CompletionTestData.event())
        var opaque = CompletionTestData.event()
        opaque.completionPayload = .init(cloudString: "{\"schemaVersion\":44,\"future\":[1,2,3]}")
        try await local.commitSnapshot(CompletionTestData.snapshot([completed, opaque]))
        let url = await local.fileURLForTesting()
        let original = try Data(contentsOf: url)
        for event in [completed, opaque] {
            let change = MovieNightEventChange(baseline: event, proposedStart: event.proposedStart.addingTimeInterval(1))
            await #expect(throws: MovieNightPlanningError.conflict) {
                _ = try await PlanningTestSupport.commit(.change(change), to: local, actor: event.proposerUserId)
            }
        }
        let bytesAfterRejectedPlanning = try Data(contentsOf: url)
        #expect(bytesAfterRejectedPlanning == original)
    }
}
