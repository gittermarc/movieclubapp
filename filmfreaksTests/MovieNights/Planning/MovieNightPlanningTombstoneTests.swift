import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningTombstoneTests {
    @Test func aConfirmedTombstoneRevokesEvenAnUnacknowledgedOriginalCreation() async throws {
        try await withPlanningFixture { f in
            let transport = PlanningCloudTransport()
            let queue = installPlanningTestQueue(f, transport: transport)
            let event = f.nights.proposeEvent(groupId: f.group, proposedStart: f.control.instant,
                proposerUserId: f.member.id, proposerName: f.member.name)
            let patch = MovieNightEventChange(baseline: event, note: .set("Angenommen"))
            _ = await f.nights.apply(patch, authority: f.planningAuthority())
            let mergedTombstone = f.nights.mergeEvents([], deleted: [event.id], groupId: f.group)
            #expect(mergedTombstone)
            f.nights.overlayPendingPlanning(groupID: f.group)
            f.nights.persist()
            await f.nights.flushPendingPersistence()
            let containsDeletedEvent = f.nights.events(for: f.group).contains(where: { $0.id == event.id })
            #expect(!containsDeletedEvent)
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.planningRecords.first?.sourceRemoved == true)
            #expect(snapshot.planningRecords.first?.cloudPending == true)
            queue.blockedPlanningOperations.removeAll()
            await queue.flushNow()
            #expect(transport.planningSaves == 0)
            let key = MovieNightEventQueueKey(groupId: f.group, eventId: event.id)
            #expect(transport.records[key] == nil)
        }
    }

    @Test func deletionOrderedAfterALocalCommitCannotBeUndoneByItsLateReceiptOrSnapshot() async throws {
        let resources = DataSafetyResources(component: "planning-tombstone-tail")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        try await local.commitSnapshot(CompletionTestData.snapshot([event]))
        let patch = MovieNightEventChange(baseline: event, note: .set("Noch nicht veröffentlicht"))
        let receipt = try await PlanningTestSupport.commit(.change(patch), to: local, actor: event.proposerUserId)
        let removed = try await local.recordPlanningSourceRemoval(groupID: event.groupId, eventID: event.id)
        try await local.commitSnapshot(receipt.snapshot)
        let restored = try await local.loadConfirmed()
        #expect(restored.eventsByGroup[event.groupId]?.isEmpty == true)
        #expect(restored.planningRecords.first?.sourceRemoved == true)
        let store = MovieNightStore(useCloud: false, persistence: local, defaults: resources.defaults)
        await store.initialLoadTask?.value
        store.adoptPlanningRecords(removed.planningRecords)
        store.adoptPlanningRecords(receipt.snapshot.planningRecords)
        #expect(store.planningRecords.first?.sourceRemoved == true)
        await store.flushPendingPersistence()
    }

    @Test func aCurrentBoundAnswerBeatsAStaleAnswerEvenWhenTheStaleClockIsLater() async throws {
        try await withPlanningFixture { f in
            let shift = MovieNightEventChange(baseline: f.event, proposedStart: f.event.proposedStart.addingTimeInterval(3_600))
            _ = await f.nights.apply(shift, authority: f.planningAuthority())
            let current = try f.currentPlanningEvent()
            var stale = try PlanningTestSupport.bound(.accepted, event: f.event)
            stale.respondedAt = Date.distantFuture
            let answer = try PlanningTestSupport.bound(.declined, event: current)
            f.nights.responsesByGroup[f.group] = [stale]
            f.nights.mergeResponses([answer], deleted: [], groupId: f.group)
            let storedAnswer = f.nights.response(for: f.group, eventId: f.event.id, userId: f.member.id)
            let actual = try #require(storedAnswer)
            #expect(actual == answer)
            f.nights.mergeResponses([stale], deleted: [], groupId: f.group)
            let answerAfterStaleMerge = f.nights.response(for: f.group, eventId: f.event.id, userId: f.member.id)
            #expect(answerAfterStaleMerge == answer)
            let counts = MovieNightEffectiveResponses.counts(event: current, responses: [stale, answer], members: [f.member.id])
            #expect(counts.declined == 1)
            #expect(counts.accepted == 0)
        }
    }
}
