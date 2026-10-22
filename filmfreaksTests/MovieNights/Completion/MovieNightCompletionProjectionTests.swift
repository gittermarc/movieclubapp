import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionProjectionTests {
    @Test func homeExcludesCompletedAndQuarantinedFactsButCalendarRetainsThem() throws {
        let event = CompletionTestData.event(status: .cancelled)
        let completed = try CompletionTestData.completed(event)
        var broken = CompletionTestData.event()
        broken.completionPayload = .init(cloudString: "{broken")
        #expect(!completed.permitsProposalActions)
        #expect(!broken.permitsProposalActions)
        #expect(event.permitsProposalActions)
        var future = CompletionTestData.event()
        future.proposedStart = CompletionTestData.date.addingTimeInterval(3_600)
        var calendar = Calendar(identifier: .gregorian)
        let zone = TimeZone(secondsFromGMT: 0)!
        calendar.timeZone = zone
        let focus = ClubHomeMovieNightFocus.project(events: [completed, broken, future].map { .init(event: $0) },
            groupID: event.groupId, now: CompletionTestData.date, calendar: calendar, timeZone: zone)
        #expect(focus.event?.id == future.id)
        #expect(focus.upcoming.map(\.id) == [future.id])
        #expect(!focus.containsActionableEvent(completed.id))
        #expect(!focus.containsActionableEvent(broken.id))
        let month = MovieNightCalendarSnapshotBuilder.build(events: [completed, broken, future],
            monthAnchor: event.proposedStart, selectedDay: event.proposedStart, calendar: calendar)
        #expect(Set(month.eventsInMonth.map(\.id)) == Set([completed.id, broken.id, future.id]))
        var otherMonth = completed
        otherMonth.proposedStart = calendar.date(byAdding: .month, value: 1, to: event.proposedStart)!
        let filtered = MovieNightCalendarSnapshotBuilder.build(events: [otherMonth],
            monthAnchor: event.proposedStart, selectedDay: event.proposedStart, calendar: calendar)
        #expect(filtered.eventsInMonth.isEmpty)
    }

    @Test func cloudMergesPreserveAcceptedCompletionAndRejectDifferentFactsWithoutMixing() async throws {
        let resources = DataSafetyResources(component: "completion-merge")
        let store = MovieNightStore(useCloud: false,
            persistence: MovieNightLocalPersistence(baseDirectory: resources.rootURL), defaults: resources.defaults)
        await store.initialLoadTask?.value
        let event = CompletionTestData.event()
        let completed = try CompletionTestData.completed(event)
        store.eventsByGroup[event.groupId] = [completed]
        var olderCloud = event
        olderCloud.updatedAt = event.updatedAt.addingTimeInterval(10_000)
        olderCloud.status = .open
        #expect(store.mergeEvents([olderCloud], deleted: [], groupId: event.groupId))
        #expect(store.events(for: event.groupId).first?.completion == completed.completion)
        #expect(store.events(for: event.groupId).first?.phaseTitle == "Abgeschlossen")
        let beforeConflict = store.eventsByGroup
        var competing = try CompletionTestData.completed(event)
        competing.note = "Diese Felder dürfen nicht in den lokalen Abschluss gemischt werden"
        competing.updatedAt = olderCloud.updatedAt.addingTimeInterval(1_000)
        #expect(!store.mergeEvents([competing], deleted: [], groupId: event.groupId))
        #expect(store.eventsByGroup == beforeConflict)
        #expect(store.completionIssuesByEvent[event.id] != nil)
        #expect(!store.mergeEvents([], deleted: [event.id], groupId: event.groupId))
        #expect(store.eventsByGroup == beforeConflict)
        store.setResponse(groupId: event.groupId, eventId: event.id, userId: CompletionTestData.actor,
            userName: "Gleicher Anzeigename", decision: .declined)
        store.updateEvent(groupId: event.groupId, eventId: event.id, status: .open)
        #expect(store.events(for: event.groupId).first?.phaseTitle == "Abgeschlossen")
        store.deleteEvent(groupId: event.groupId, eventId: event.id)
        #expect(store.events(for: event.groupId).first?.completion == completed.completion)
        await store.flushPendingPersistence()
        try resources.dispose()
    }

    @Test func completionFromOlderRemoteEventIsStillAnIndependentFact() async throws {
        let resources = DataSafetyResources(component: "completion-older-fact")
        let store = MovieNightStore(useCloud: false,
            persistence: MovieNightLocalPersistence(baseDirectory: resources.rootURL), defaults: resources.defaults)
        await store.initialLoadTask?.value
        let event = CompletionTestData.event()
        var local = event
        local.updatedAt = event.updatedAt.addingTimeInterval(1_000)
        local.note = "Neuere Terminnotiz"
        let remote = try CompletionTestData.completed(event)
        store.eventsByGroup[event.groupId] = [local]
        #expect(store.mergeEvents([remote], deleted: [], groupId: event.groupId))
        #expect(store.events(for: event.groupId).first?.completion == remote.completion)
        #expect(store.events(for: event.groupId).first?.note == local.note)
        await store.flushPendingPersistence()
        try resources.dispose()
    }
}
