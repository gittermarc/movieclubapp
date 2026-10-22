import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ClubHomeMovieNightActionTests {
    private let fixture = ClubHomeTestFixture()

    @Test func capturedCardActionOpensTheCurrentNightAfterStartAndRejectsItsExactExpiry() {
        let event = fixture.event(1, start: fixture.now, status: .scheduled)
        let request = ClubHomeActionRequest(context: fixture.context(), action: .movieNight(eventID: event.id))
        let live = fixture.input(events: [event], now: fixture.now.addingTimeInterval(60))
        #expect(ClubHomeSnapshotBuilder.build(input: live).nextMovieNight?.event.id == event.id)
        #expect(ClubHomeActionResolver.resolve(request, input: live) == .navigate(.movieNight(event.id)))
        let end = fixture.date(year: 2026, month: 10, day: 19)
        expectUnavailable(ClubHomeActionResolver.resolve(request, input: fixture.input(events: [event], now: end)))
    }

    @Test func liveInventoryRejectsAFormerFocusAfterANewerNightStartsButKeepsFutureResponseTargets() {
        let old = fixture.event(1, start: fixture.now.addingTimeInterval(-60))
        let current = fixture.event(2, start: fixture.now)
        let future = fixture.event(3)
        let input = fixture.input(events: [old, current, future])
        expectUnavailable(resolve(old, input: input))
        #expect(resolve(current, input: input) == .navigate(.movieNight(current.id)))
        #expect(resolve(future, input: input) == .navigate(.movieNight(future.id)))
        for events in [[], [fixture.event(2, start: fixture.now, status: .cancelled)],
                       [fixture.event(2, start: fixture.now, group: "other")]] {
            expectUnavailable(resolve(current, input: fixture.input(events: events)))
        }
    }

    @Test func personalAndGroupActivationRoundTripsNeverReviveABegunNightAction() {
        let event = fixture.event(1, start: fixture.now.addingTimeInterval(-1))
        let original = ClubHomeContext(writeContext: fixture.activation,
            personalRatingContext: fixture.context().personalRatingContext, personalActivationID: fixture.uuid(100))
        let request = ClubHomeActionRequest(context: original, action: .movieNight(eventID: event.id))
        let returnedProfile = ClubHomeContext(writeContext: original.writeContext,
            personalRatingContext: original.personalRatingContext, personalActivationID: fixture.uuid(101))
        expectUnavailable(ClubHomeActionResolver.resolve(request, input: fixture.input(events: [event], context: returnedProfile)))
        let activation = MovieRatingWriteContext(groupId: "club", activationID: fixture.uuid(102))
        let returnedGroup = ClubHomeContext(writeContext: activation,
            personalRatingContext: ContentPersonalRatingContext(groupId: "club", userGroupId: "club",
                selectedUser: fixture.member, members: [fixture.member], writeContext: activation),
            personalActivationID: original.personalActivationID)
        expectUnavailable(ClubHomeActionResolver.resolve(request, input: fixture.input(events: [event], context: returnedGroup)))
    }

    private func resolve(_ event: ClubHomeMovieNightInput, input: ClubHomeSnapshotInput) -> ClubHomeActionResolver.Resolution {
        ClubHomeActionResolver.resolve(.init(context: input.context, action: .movieNight(eventID: event.id)), input: input)
    }

    private func expectUnavailable(_ result: ClubHomeActionResolver.Resolution) {
        guard case .unavailable(let message) = result else {
            Issue.record("Ein veralteter Filmabendauftrag darf nicht navigieren.")
            return
        }
        #expect(!message.isEmpty)
    }
}
