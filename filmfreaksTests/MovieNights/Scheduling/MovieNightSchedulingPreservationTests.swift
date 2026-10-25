import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightSchedulingPreservationTests {
    @Test func legacyScheduledReadsKeepTheirBytesAndDoNotInventAnActor() async throws {
        let resources = DataSafetyResources(component: "scheduling-legacy-read")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event(status: .scheduled)
        try await local.commitSnapshot(CompletionTestData.snapshot([event]))
        let url = await local.fileURLForTesting()
        let before = try Data(contentsOf: url)
        let first = try await local.loadConfirmed()
        let second = try await local.loadConfirmed()
        #expect(first == second)
        #expect(first.eventsByGroup[event.groupId] == [event])
        #expect(first.planningRecords.isEmpty)
        #expect(!event.hasExplicitScheduling)
        #expect(event.explicitScheduling == nil)
        let after = try Data(contentsOf: url)
        #expect(after == before)
    }

    @Test func unknownVersionDamagedAndWronglyTypedPayloadsRoundTripAndBlockContradictoryWrites() throws {
        let payloads: [MovieNightPlanningPayload] = [
            .init(cloudString: "{\"schemaVersion\":99,\"future\":[1,2,3]}"),
            .init(cloudString: "broken scheduling JSON"),
            .init(quarantinedJSON: .null),
            .init(quarantinedJSON: .object(["unknown": .array([.null, .number(123)])]))
        ]
        for payload in payloads {
            var event = CompletionTestData.event()
            event.schedulingPayload = payload
            let bytes = try CompletionTestData.encode(event)
            let decoded = try CompletionTestData.decode(MovieNightEvent.self, data: bytes)
            #expect(decoded.schedulingPayload == payload)
            #expect(decoded.schedulingIssue != nil)
            let roundTrip = try CompletionTestData.encode(decoded)
            #expect(roundTrip == bytes)
            let commands = [
                SchedulingTestSupport.command(decoded),
                SchedulingTestSupport.command(decoded, action: .release(automaticStatus: .open)),
                MovieNightEventChange(baseline: decoded, status: .cancelled),
                MovieNightEventChange(baseline: decoded, note: .set("Nicht überschreiben")),
                MovieNightEventChange(baseline: decoded, proposedStart: event.proposedStart.addingTimeInterval(3_600))
            ]
            for command in commands {
                #expect(throws: MovieNightPlanningError.unreadable) {
                    try command.apply(to: decoded, actorID: decoded.proposerUserId)
                }
            }
        }
    }

    @Test func malformedIdentityAndTermBindingsDoNotConfirmAnotherEventOrAnotherDate() throws {
        let event = CompletionTestData.event(status: .open)
        let established = try SchedulingTestSupport.establish(event)
        var foreign = established
        foreign.id = UUID()
        #expect(foreign.schedulingIssue != nil)
        #expect(!foreign.hasExplicitScheduling)
        var changedDate = established
        changedDate.proposedStart = event.proposedStart.addingTimeInterval(3_600)
        #expect(!changedDate.hasExplicitScheduling)
        let changedStatus = SchedulingTestSupport.status(changedDate, responses: [])
        #expect(changedStatus == .open)
        var foreignGroup = established
        foreignGroup.groupId = "another-club"
        #expect(foreignGroup.schedulingIssue != nil)
        #expect(!foreignGroup.hasExplicitScheduling)
        var foreignProposer = established
        foreignProposer.proposerUserId = UUID()
        #expect(foreignProposer.schedulingIssue != nil)
        #expect(!foreignProposer.hasExplicitScheduling)
    }

    @Test func fieldlessOpenCannotEraseFactButAnExplicitReleaseCan() throws {
        let event = CompletionTestData.event(status: .open)
        let established = try SchedulingTestSupport.establish(event)
        var oldProducer = established
        oldProducer.status = .open
        oldProducer.schedulingPayload = nil
        oldProducer.updatedAt = established.updatedAt.addingTimeInterval(100)
        let retained = try MovieNightPlanningMerge.preferred(local: established, remote: oldProducer, records: [])
        #expect(retained.schedulingPayload == established.schedulingPayload)
        let retainedStatus = SchedulingTestSupport.status(retained, responses: [])
        #expect(retainedStatus == .scheduled)
        let released = try SchedulingTestSupport.command(established, action: .release(automaticStatus: .open))
            .apply(to: established, actorID: event.proposerUserId)
        let remoteRelease = try MovieNightPlanningMerge.preferred(local: established, remote: released, records: [])
        #expect(remoteRelease.schedulingPayload == released.schedulingPayload)
        #expect(!remoteRelease.hasExplicitScheduling)
        let releaseStatus = SchedulingTestSupport.status(remoteRelease, responses: [])
        #expect(releaseStatus == .open)
    }

    @Test func completedAndUnknownCompletionKeepSchedulingBytesDuringRejectedActions() async throws {
        let resources = DataSafetyResources(component: "scheduling-final-facts")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let established = try SchedulingTestSupport.establish(CompletionTestData.event(status: .open))
        let completed = try CompletionTestData.completed(established)
        var opaque = established
        opaque.id = UUID()
        opaque.completionPayload = .init(cloudString: "{\"schemaVersion\":77,\"future\":\"keep\"}")
        try await local.commitSnapshot(CompletionTestData.snapshot([completed, opaque]))
        let url = await local.fileURLForTesting()
        let bytes = try Data(contentsOf: url)
        for event in [completed, opaque] {
            let changes = [SchedulingTestSupport.command(event),
                SchedulingTestSupport.command(event, action: .release(automaticStatus: .open)),
                MovieNightEventChange(baseline: event, status: .open)]
            for change in changes {
                await #expect(throws: MovieNightPlanningError.conflict) {
                    _ = try await PlanningTestSupport.commit(.change(change), to: local, actor: event.proposerUserId)
                }
            }
        }
        let bytesAfter = try Data(contentsOf: url)
        #expect(bytesAfter == bytes)
    }
}
