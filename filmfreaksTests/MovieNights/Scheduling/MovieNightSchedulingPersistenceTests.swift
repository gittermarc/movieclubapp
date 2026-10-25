import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightSchedulingPersistenceTests {
    @Test func confirmedFactResponsesAndActivitySurviveOfflineRestartOldSnapshotsAndIdenticalRetry() async throws {
        let resources = DataSafetyResources(component: "scheduling-restart")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event(status: .open)
        let declinedID = UUID(uuidString: "00000000-0000-4000-8000-000000000005")!
        let responses = try SchedulingTestSupport.responses(event, declined: [declinedID])
        var original = CompletionTestData.snapshot([event])
        original.responsesByGroup[event.groupId] = responses
        try await local.commitSnapshot(original)
        let command = SchedulingTestSupport.command(event)
        let accepted = try await PlanningTestSupport.commit(.change(command), to: local, actor: event.proposerUserId)
        let acceptedEvent = try #require(accepted.record?.event)
        #expect(acceptedEvent.hasExplicitScheduling)
        #expect(accepted.record?.cloudPending == true)
        try await local.commitSnapshot(original)
        try await local.commitSnapshot(CompletionTestData.snapshot([]))
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let loaded = try await restarted.loadConfirmed()
        #expect(loaded.eventsByGroup[event.groupId] == [acceptedEvent])
        #expect(loaded.responsesByGroup[event.groupId] == responses)
        #expect(loaded.planningRecords.count == 1)
        #expect(loaded.activityByGroup[event.groupId]?.count == 1)
        let recovered = try #require(SchedulingTestSupport.record(loaded, operationID: command.operationID))
        #expect(recovered.command == .change(command))
        #expect(recovered.cloudPending)
        #expect(recovered.activity?.id == command.operationID)
        let url = await restarted.fileURLForTesting()
        let bytes = try Data(contentsOf: url)
        let repeated = try await PlanningTestSupport.commit(.change(command), to: restarted, actor: event.proposerUserId)
        #expect(repeated.record == recovered)
        let afterRetry = try Data(contentsOf: url)
        #expect(afterRetry == bytes)
    }

    @Test func competingEstablishmentAndAnOldReleaseCannotReplaceTheNewerFact() async throws {
        let resources = DataSafetyResources(component: "scheduling-conflicts")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event(status: .open)
        try await local.commitSnapshot(CompletionTestData.snapshot([event]))
        let first = SchedulingTestSupport.command(event)
        let competing = SchedulingTestSupport.command(event)
        let receipt = try await PlanningTestSupport.commit(.change(first), to: local, actor: event.proposerUserId)
        let established = try #require(receipt.record?.event)
        await #expect(throws: MovieNightPlanningError.conflict) {
            _ = try await PlanningTestSupport.commit(.change(competing), to: local, actor: event.proposerUserId)
        }
        let duplicate = SchedulingTestSupport.command(established)
        let noop = try await PlanningTestSupport.commit(.change(duplicate), to: local, actor: event.proposerUserId)
        #expect(noop.record == nil)
        #expect(noop.snapshot.planningRecords.count == 1)
        let release = SchedulingTestSupport.command(established, action: .release(automaticStatus: .open))
        let releasedReceipt = try await PlanningTestSupport.commit(.change(release), to: local, actor: event.proposerUserId)
        let released = try #require(releasedReceipt.record?.event)
        let newCommand = SchedulingTestSupport.command(released)
        let newestReceipt = try await PlanningTestSupport.commit(.change(newCommand), to: local, actor: event.proposerUserId)
        let newest = try #require(newestReceipt.record?.event)
        let staleRelease = SchedulingTestSupport.command(established, action: .release(automaticStatus: .open))
        await #expect(throws: MovieNightPlanningError.conflict) {
            _ = try await PlanningTestSupport.commit(.change(staleRelease), to: local, actor: event.proposerUserId)
        }
        let oldRetry = try await PlanningTestSupport.commit(.change(release), to: local, actor: event.proposerUserId)
        #expect(oldRetry.snapshot.eventsByGroup[event.groupId] == [newest])
        try await local.acknowledgePlanning(operationIDs: [first.operationID, release.operationID])
        try await local.commitSnapshot(newestReceipt.snapshot)
        let afterOldACK = try await local.loadConfirmed()
        let pending = afterOldACK.planningRecords.map(\.cloudPending)
        #expect(pending == [false, false, true])
        #expect(afterOldACK.eventsByGroup[event.groupId] == [newest])
        #expect(newest.hasExplicitScheduling)
    }

    @Test func writeAndReadBackFailuresDoNotInventSuccessAndSameIDRecoversExactlyOnce() async throws {
        let resources = DataSafetyResources(component: "scheduling-io")
        defer { try? resources.dispose() }
        let files = CompletionWorkflowFaultAccess()
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL, fileAccess: files.nightAccess)
        let event = CompletionTestData.event(status: .open)
        try await local.commitSnapshot(CompletionTestData.snapshot([event]))
        let command = SchedulingTestSupport.command(event)
        files.failWrite("movieNights.json")
        await #expect(throws: CompletionWorkflowFaultAccess.Fault.write) {
            _ = try await PlanningTestSupport.commit(.change(command), to: local, actor: event.proposerUserId)
        }
        let afterFailure = try await local.loadConfirmed()
        #expect(afterFailure.eventsByGroup[event.groupId] == [event])
        #expect(afterFailure.planningRecords.isEmpty)
        files.failWrite("movieNights.json", readBack: true)
        await #expect(throws: CompletionWorkflowFaultAccess.Fault.readBack) {
            _ = try await PlanningTestSupport.commit(.change(command), to: local, actor: event.proposerUserId)
        }
        let recovered = try await PlanningTestSupport.commit(.change(command), to: local, actor: event.proposerUserId)
        #expect(recovered.record?.id == command.operationID)
        #expect(recovered.record?.event?.hasExplicitScheduling == true)
        #expect(recovered.snapshot.planningRecords.count == 1)
        #expect(recovered.snapshot.activityByGroup[event.groupId]?.count == 1)
    }
}
