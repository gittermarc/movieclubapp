import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ClubHomeDashboardProjectionTests {
    private let fixture = ClubHomeTestFixture()

    @Test func fullPendingListRetainsDateOrderAndOwnDecisionWithoutPreviewTruncation() {
        let events = (1...6).map { fixture.event($0, start: fixture.now.addingTimeInterval(Double($0) * 60)) }
        let responses = [
            fixture.response(event: events[0], decision: .accepted),
            fixture.response(event: events[1], decision: .declined),
            fixture.response(event: events[2], decision: .pending)
        ]
        let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(events: Array(events.reversed()), responses: responses))

        #expect(snapshot.nextMovieNight?.ownResponse == .accepted)
        #expect(snapshot.pendingResponseNights.map(\.event.id) == Array(events.dropFirst(2)).map(\.id))
        #expect(snapshot.pendingResponseNights.map(\.event.id) == snapshot.pendingResponseEventIDs)
        #expect(snapshot.pendingResponseNights.allSatisfy { $0.ownResponse == .pending })
        #expect(snapshot.pendingResponseNights.count == 4)
    }

    @Test func noSelectedProfileKeepsGroupNightButHasNoPersonalResponseOrTasks() {
        let context = ClubHomeContext(writeContext: fixture.activation,
            personalRatingContext: ContentPersonalRatingContext(
                groupId: "club", userGroupId: "club", selectedUser: nil,
                members: [fixture.member], writeContext: fixture.activation))
        let event = fixture.event(1)
        let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(
            movies: [fixture.movie(1)], events: [event], context: context))

        #expect(snapshot.nextMovieNight?.event.id == event.id)
        #expect(snapshot.nextMovieNight?.ownResponse == .unavailable)
        #expect(snapshot.pendingResponseNights.isEmpty)
        #expect(snapshot.missingRatingMovieIDs.isEmpty)
        #expect(!snapshot.context.hasPersonalContext)
    }

    @Test func fullMissingIdentitiesAndMissingDatesRemainDistinctFromSmallPreviewAndYearProgress() {
        let dated = fixture.movie(1, watched: fixture.now)
        let undated = (2...6).map { fixture.movie($0) }
        let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: undated + [dated]))

        #expect(snapshot.missingRatingCount == 6)
        #expect(snapshot.missingRatingMovieIDs.count == 6)
        #expect(snapshot.missingRatingPreview.count == 3)
        #expect(snapshot.missingRatingPreview.first?.id == dated.id)
        #expect(snapshot.watchedMovieCount == 6)
        #expect(snapshot.undatedMovieCount == 5)
        #expect(snapshot.yearlyGoal.watchedCount == 1)
    }

    @Test func unavailableSourceIsExplicitAndReadingDoesNotFabricateAnExplicitYearTarget() {
        let input = fixture.input()
        let source = ClubHomeSourceState(isLoading: false,
            refreshMessage: "Die Sammlung konnte nicht geladen werden.", isCollectionAvailable: false)
        let snapshot = ClubHomeSnapshotBuilder.build(input: ClubHomeSnapshotInput(
            context: input.context, movies: [], events: [], responses: [], goalsByYear: [:],
            sourceState: source, now: input.now, calendar: input.calendar, timeZone: input.timeZone))

        #expect(snapshot.sourceState == source)
        #expect(!snapshot.sourceState.isCollectionAvailable)
        #expect(snapshot.yearlyGoal.isSuggestedDefault)
        #expect(snapshot.insight == nil)
    }
}
