import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ClubHomeMovieNightTests {
    private let fixture = ClubHomeTestFixture()

    @Test func missingAndExplicitPendingResponsesCountIncludingTheProposer() {
        let noResponse = fixture.event(1)
        let pending = fixture.event(2)
        let accepted = fixture.event(3)
        let declined = fixture.event(4)
        let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(
            events: [declined, accepted, pending, noResponse],
            responses: [
                fixture.response(event: pending, decision: .pending),
                fixture.response(event: accepted, decision: .accepted),
                fixture.response(event: declined, decision: .declined)
            ]
        ))

        #expect(snapshot.pendingResponseEventIDs == [noResponse.id, pending.id])
        #expect(snapshot.pendingResponseCount == 2)
        #expect(noResponse.proposerUserId == fixture.member.id)
    }

    @Test func nextNightUsesStartThenUUIDAndKeepsProposalDistinctFromScheduled() {
        let earlierUUID = fixture.event(1, status: .open)
        let laterUUID = fixture.event(2, status: .scheduled)
        let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [laterUUID, earlierUUID]))

        #expect(snapshot.nextMovieNight?.event.id == earlierUUID.id)
        #expect(snapshot.nextMovieNight?.event.status == .open)
        #expect(ClubHomeSnapshotBuilder.build(input: fixture.input(events: [laterUUID]))
            .nextMovieNight?.event.status == .scheduled)
    }

    @Test func recentlyStartedNightStaysInFocusButNotInFutureResponseTasks() {
        let past = fixture.event(1, start: fixture.now.addingTimeInterval(-1), status: .scheduled)
        let cancelled = fixture.event(2, status: .cancelled)
        let foreign = fixture.event(3, group: "other")
        let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [past, cancelled, foreign]))

        #expect(snapshot.nextMovieNight?.event == past)
        #expect(snapshot.nextMovieNight?.timing.hasReachedStart == true)
        #expect(snapshot.pendingResponseCount == 0)
        #expect(past.status == .scheduled)
        #expect(cancelled.status == .cancelled)
    }

    @Test func exactStartAndTheMomentAfterKeepTheNightUntilItsFocusBoundary() {
        let event = fixture.event(1, start: fixture.now)
        let atStart = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [event]))
        let afterStart = ClubHomeSnapshotBuilder.build(input: fixture.input(
            events: [event], now: fixture.now.addingTimeInterval(0.001)
        ))

        #expect(atStart.nextMovieNight?.event.id == event.id)
        #expect(atStart.nextRefreshAt > fixture.now)
        #expect(atStart.nextRefreshAt == fixture.date(year: 2026, month: 10, day: 19))
        #expect(afterStart.nextMovieNight?.event.id == event.id)
        #expect(afterStart.pendingResponseCount == 0)
    }

    @Test func acceptedCountIgnoresRemovedMembersAndPreservesHistoricalResponses() {
        let event = fixture.event(1)
        let removed = User(name: "Früheres Mitglied")
        let responses = [
            fixture.response(event: event, decision: .accepted),
            fixture.response(event: event, user: removed, decision: .accepted)
        ]
        let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [event], responses: responses))

        #expect(snapshot.nextMovieNight?.acceptedMemberCount == 1)
        #expect(snapshot.nextMovieNight?.currentMemberCount == 1)
        #expect(responses.count == 2)
        #expect(responses.last?.userId == removed.id)
    }

    @Test func invalidOrOldPersonalContextShowsNoPersonalResponses() {
        let event = fixture.event(1)
        let oldActivation = MovieRatingWriteContext(groupId: "club", activationID: UUID())
        let contexts = [
            fixture.context(members: []), fixture.context(userGroup: "other"),
            fixture.context(personalWriteContext: oldActivation),
            ClubHomeContext(
                writeContext: fixture.activation,
                personalRatingContext: ContentPersonalRatingContext(
                    groupId: "club", userGroupId: "club", selectedUser: nil,
                    members: [fixture.member], writeContext: fixture.activation
                )
            )
        ]
        for context in contexts {
            let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [event], context: context))
            #expect(snapshot.pendingResponseCount == 0)
        }
        #expect(!fixture.context(userGroup: "other").hasCurrentMembers)
    }
}
