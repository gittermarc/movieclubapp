import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ClubHomeVisualProjectionTests {
    private let fixture = ClubHomeTestFixture()

    @Test func currentRatingsRequireKnownSubmittedContributionsAndAReadyNonemptyCollection() {
        let text = Rating(reviewerId: fixture.member.id, reviewerName: fixture.member.name,
                          scores: [:], comment: "Gespeicherter Text")
        let movies = [fixture.movie(1, ratings: [text])]
        #expect(snapshot(movies: movies).personalRatingsState == .current)
        #expect(snapshot(movies: []).personalRatingsState == .empty)
        #expect(snapshot(movies: [], state: ClubHomeSourceState(isLoading: true)).personalRatingsState == .loading)
        #expect(snapshot(movies: movies, state: ClubHomeSourceState(isLoading: true)).personalRatingsState == .incomplete)
        #expect(snapshot(movies: movies, state: ClubHomeSourceState(refreshMessage: "Offlinefehler"))
            .personalRatingsState == .incomplete)
        #expect(snapshot(movies: movies, state: ClubHomeSourceState(isCollectionAvailable: false))
            .personalRatingsState == .unavailable)
        #expect(snapshot(movies: [], state: ClubHomeSourceState(refreshMessage: "Nicht vollständig"))
            .personalRatingsState == .incomplete)
    }

    @Test func ambiguousLegacyRatingsAndInvalidPersonalContextsNeverClaimCompletion() {
        let legacy = Rating(reviewerName: fixture.member.name, scores: [:], comment: "Alt")
        let ambiguous = fixture.movie(1, ratings: [legacy,
            Rating(reviewerName: fixture.member.name, scores: [:], comment: "Auch alt")])
        let value = snapshot(movies: [ambiguous])
        #expect(value.missingRatingCount == 0)
        #expect(value.personalRatingsState == .incomplete)
        for context in [fixture.context(members: []), fixture.context(userGroup: "other")] {
            let input = fixture.input(movies: [ambiguous], context: context)
            #expect(ClubHomeSnapshotBuilder.build(input: input).personalRatingsState == .unavailable)
        }
    }

    @Test func visualPreviewsRetainFullCountsAndExistingSortOrder() {
        let movies = (1...8).map {
            fixture.movie($0, title: "Film \($0)", watched: fixture.now.addingTimeInterval(Double(-$0)))
        }
        let events = (1...7).map { fixture.event($0, start: fixture.now.addingTimeInterval(Double($0 * 60))) }
        let result = ClubHomeSnapshotBuilder.build(input: fixture.input(
            movies: Array(movies.reversed()), events: Array(events.reversed()),
            responses: [fixture.response(event: events[0], decision: .accepted)]))
        #expect(result.personalRatingsState == .missing)
        #expect(result.missingRatingCount == 8)
        #expect(result.missingRatingPreview.map(\.id) == movies.prefix(3).map(\.id))
        #expect(result.missingRatingMovieIDs == movies.map(\.id))
        #expect(result.pendingResponseCount == 6)
        #expect(result.pendingResponseNights.map(\.event.id) == events.dropFirst().map(\.id))
    }

    @Test func ringBoundsDoNotChangeActualCountsOrTreatSuggestionsAsSetGoals() {
        let movies = (1...7).map { fixture.movie($0, watched: fixture.now) }
        let exceeded = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: movies, goals: [2026: 3]))
        #expect(exceeded.yearlyGoal.hasExplicitTarget)
        #expect(exceeded.yearlyGoal.watchedCount == 7)
        #expect(exceeded.yearlyGoal.target == 3)
        #expect(exceeded.yearlyGoal.progress == 1)
        let suggested = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: movies))
        #expect(suggested.yearlyGoal.isSuggestedDefault)
        #expect(!suggested.yearlyGoal.hasExplicitTarget)
        for invalid in [0, -1, Int.min] {
            let goal = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: movies, goals: [2026: invalid])).yearlyGoal
            #expect(!goal.hasExplicitTarget)
            #expect(goal.progress == 0)
            #expect(goal.progress.isFinite)
            #expect(goal.target == invalid)
        }
        #expect(ClubHomeYearlyGoal(year: 2026, watchedCount: -1, target: 2, isSuggestedDefault: false).progress == 0)
        let unavailable = ClubHomeYearlyGoal(year: 2026, watchedCount: 7, target: 3,
            isSuggestedDefault: false, isAvailable: false)
        #expect(!unavailable.hasExplicitTarget)
        #expect(unavailable.progress == 0)
    }

    @Test func unassignedWatchDatesDoNotBecomeYearlyProgress() {
        let value = snapshot(movies: [fixture.movie(1), fixture.movie(2, watched: fixture.now)])
        #expect(value.watchedMovieCount == 2)
        #expect(value.undatedMovieCount == 1)
        #expect(value.yearlyGoal.watchedCount == 1)
        let undated = snapshot(movies: [fixture.movie(1)])
        #expect(undated.undatedMovieCount == undated.watchedMovieCount)
        #expect(undated.yearlyGoal.watchedCount == 0)
    }

    @Test func goalContextHandoffsKeepTheCountButCannotDisplayAnotherActivationsTargetAsSet() {
        let input = ClubHomeSnapshotInput(context: fixture.context(), movies: [fixture.movie(1, watched: fixture.now)],
            events: [], responses: [], goalsByYear: [2026: 24], areGoalsAvailable: false,
            now: fixture.now, calendar: fixture.calendar, timeZone: fixture.calendar.timeZone)
        let goal = ClubHomeSnapshotBuilder.build(input: input).yearlyGoal
        #expect(goal.watchedCount == 1)
        #expect(!goal.isAvailable)
        #expect(!goal.hasExplicitTarget)
        #expect(goal.progress == 0)
    }

    private func snapshot(movies: [Movie], state: ClubHomeSourceState = .ready) -> ClubHomeSnapshot {
        ClubHomeSnapshotBuilder.build(input: ClubHomeSnapshotInput(
            context: fixture.context(), movies: movies, events: [], responses: [], goalsByYear: [:],
            sourceState: state, now: fixture.now, calendar: fixture.calendar, timeZone: fixture.calendar.timeZone))
    }
}
