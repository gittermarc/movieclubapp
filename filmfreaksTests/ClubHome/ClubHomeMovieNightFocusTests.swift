import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ClubHomeMovieNightFocusTests {
    private let fixture = ClubHomeTestFixture()

    @Test(arguments: [-1.0, 0.0, 0.001])
    func startBoundaryKeepsTheSameNightAndSeparatesResponseTasks(offset: Double) {
        let event = fixture.event(1, start: fixture.now, status: .scheduled)
        let now = fixture.now.addingTimeInterval(offset)
        let value = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [event], now: now))
        #expect(value.nextMovieNight?.event == event)
        #expect(value.nextMovieNight?.timing.hasReachedStart == (offset >= 0))
        #expect(value.pendingResponseEventIDs == (offset <= 0 ? [event.id] : []))
        #expect(value.nextRefreshAt == (offset < 0 ? event.proposedStart
            : fixture.date(year: 2026, month: 10, day: 19)))
    }

    @Test(arguments: [-0.001, 0.0, 0.001])
    func localDayEndIsExclusiveAndAnExpiredUneditedNightCannotBlockTheNext(offset: Double) {
        let old = fixture.event(1, start: fixture.now, status: .open)
        let end = fixture.date(year: 2026, month: 10, day: 19)
        let next = fixture.event(2, start: end.addingTimeInterval(3_600))
        let value = ClubHomeSnapshotBuilder.build(input: fixture.input(
            events: [old, next], now: end.addingTimeInterval(offset)))
        #expect(value.nextMovieNight?.event.id == (offset < 0 ? old.id : next.id))
        #expect(value.pendingResponseEventIDs == [next.id])
        #expect(old.status == .open)
    }

    @Test func latestBegunWinsWithStableIDTiesRegardlessOfInputOrder() {
        let older = fixture.event(1, start: fixture.now.addingTimeInterval(-3_600))
        let first = fixture.event(2, start: fixture.now.addingTimeInterval(-60))
        let second = fixture.event(3, start: first.proposedStart)
        let future = fixture.event(4, start: fixture.now.addingTimeInterval(60))
        let ignored = fixture.event(5, start: fixture.now, status: .cancelled)
        let foreign = fixture.event(6, start: fixture.now, group: "other")
        let events = [older, second, future, ignored, foreign, first]
        for order in [events, Array(events.reversed())] {
            let value = ClubHomeSnapshotBuilder.build(input: fixture.input(events: order))
            #expect(value.nextMovieNight?.event.id == first.id)
            #expect(value.pendingResponseEventIDs == [future.id])
            #expect(value.nextRefreshAt == future.proposedStart)
        }
        let atNewStart = ClubHomeSnapshotBuilder.build(input: fixture.input(events: events, now: future.proposedStart))
        #expect(atNewStart.nextMovieNight?.event.id == future.id)
    }

    @Test func futureFallbackKeepsStartAndIDOrderAndExcludesCancelledForeignAndExpiredNights() {
        let first = fixture.event(1)
        let tied = fixture.event(2, start: first.proposedStart)
        let later = fixture.event(3, start: first.proposedStart.addingTimeInterval(1))
        let cancelled = fixture.event(4, start: fixture.now, status: .cancelled)
        let foreign = fixture.event(5, start: fixture.now, group: "other")
        let expired = fixture.event(6, start: fixture.now.addingTimeInterval(-3 * 86_400))
        let value = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [later, tied, cancelled, foreign, expired, first]))
        #expect(value.nextMovieNight?.event.id == first.id)
        #expect(value.pendingResponseEventIDs == [first.id, tied.id, later.id])
        #expect(value.nextRefreshAt == first.proposedStart)
        let empty = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [cancelled, foreign, expired]))
        #expect(empty.nextMovieNight == nil)
        #expect(empty.pendingResponseNights.isEmpty)
        #expect(empty.nextRefreshAt == fixture.date(year: 2026, month: 10, day: 19))
        let noTerms = ClubHomeSnapshotBuilder.build(input: fixture.input())
        #expect(noTerms.nextMovieNight == nil)
        #expect(noTerms.pendingResponseCount == 0)
        #expect(noTerms.nextRefreshAt == empty.nextRefreshAt)
    }

    @Test func ownResponseAndStatusStayVisibleWithoutAddingBegunNightsToPendingResponses() {
        let past = fixture.event(1, start: fixture.now.addingTimeInterval(-60), status: .scheduled)
        let future = fixture.event(2)
        for decision in [MovieNightResponse.Decision.pending, .accepted, .declined] {
            let value = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [past, future],
                responses: [fixture.response(event: past, decision: decision)]))
            #expect(value.nextMovieNight?.event.status == .scheduled)
            #expect(value.nextMovieNight?.ownResponse == (decision == .accepted ? .accepted
                : decision == .declined ? .declined : .pending))
            #expect(value.pendingResponseEventIDs == [future.id])
            #expect(value.pendingResponseNights.map(\.event.id) == [future.id])
        }
    }

    @Test func localContextAndNamedDefaultGroupRemainDifferent() {
        let named = fixture.event(1, start: fixture.now, group: "default")
        let local = fixture.event(2, start: fixture.now, group: "")
        let projection = ClubHomeMovieNightFocus.project(events: [named, local], groupID: nil,
            now: fixture.now, calendar: fixture.calendar, timeZone: fixture.calendar.timeZone)
        #expect(projection.event?.id == local.id)
        #expect(!projection.containsActionableEvent(named.id))
    }
}
