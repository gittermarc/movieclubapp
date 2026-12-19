import Foundation
import Testing
@testable import filmfreaks

struct ClubHomeYearInReviewActionTests {
    private let fixture = ClubHomeTestFixture()

    @Test func aClubWithoutAProfileCanOpenAnEmptyYearOrChooseAnEarlierYear() throws {
        let context = ClubHomeContext(writeContext: fixture.activation,
            personalRatingContext: ContentPersonalRatingContext(
                groupId: "club", userGroupId: "club", selectedUser: nil, members: [],
                writeContext: fixture.activation
            ))
        let previous = fixture.movie(1, watched: fixture.date(year: 2025, month: 12, day: 31))
        let collections: [[Movie]] = [[], [previous], [fixture.movie(2)], [previous, fixture.movie(2)]]
        for movies in collections {
            let input = fixture.input(movies: movies, context: context)
            let snapshot = ClubHomeSnapshotBuilder.build(input: input)
            #expect(snapshot.yearlyGoal.watchedCount == 0)
            #expect(!snapshot.context.hasPersonalContext)
            #expect(snapshot.sourceState.canOpenYearInReview(in: snapshot.context))
            let request = ClubHomeActionRequest(context: snapshot.context, action: .yearInReview)
            guard case .navigate(.statistics(.yearInReview(let first))) =
                    ClubHomeActionResolver.resolve(request, input: input),
                  case .navigate(.statistics(.yearInReview(let second))) =
                    ClubHomeActionResolver.resolve(request, input: input) else {
                Issue.record("Jeder ausdrückliche Einstieg muss die Statistik-Destination erreichen.")
                return
            }
            #expect(first != second)
            let index = try reviewIndex(input)
            #expect(index.availableYears == (movies.contains(previous) ? [2026, 2025] : [2026]))
        }
    }

    @Test func aReadFailureOnlyBlocksReviewAndLeavesTheGoalReachable() {
        let request = ClubHomeActionRequest(context: fixture.context(), action: .yearInReview)
        let goal = ClubHomeActionRequest(context: request.context, action: .goals)
        let failures = [
            ClubHomeSourceState(isCollectionAvailable: false),
            ClubHomeSourceState(isYearInReviewAvailable: false)
        ]
        for state in failures {
            let input = ClubHomeSnapshotInput(context: request.context, movies: [], events: [],
                responses: [], goalsByYear: [:], sourceState: state, now: fixture.now,
                calendar: fixture.calendar, timeZone: fixture.calendar.timeZone)
            #expect(!state.canOpenYearInReview(in: input.context))
            #expect(ClubHomeActionResolver.resolve(request, input: input)
                == .unavailable(ClubHomeSourceState.yearInReviewUnavailable))
            #expect(ClubHomeActionResolver.resolve(goal, input: input) == .navigate(.statistics(.goals)))
        }
        let mismatch = fixture.input(context: fixture.context(userGroup: "other"))
        #expect(!mismatch.sourceState.canOpenYearInReview(in: mismatch.context))
        let invalid = ClubHomeActionRequest(context: mismatch.context, action: .yearInReview)
        #expect(ClubHomeActionResolver.resolve(invalid, input: mismatch)
            == .unavailable(ClubHomeSourceState.yearInReviewUnavailable))
        #expect(ClubHomeSourceState(isLoading: true, refreshMessage: "Offline")
            .canOpenYearInReview(in: fixture.context()))
    }

    @Test func clubGoalsStillCountCalendarYearRowsWhileReviewNeedsUniqueIDsThroughToday() throws {
        let duplicate = fixture.movie(2, watched: fixture.now)
        let later = fixture.date(year: 2026, month: 12, day: 31)
        let input = fixture.input(movies: [
            fixture.movie(1, watched: fixture.now), duplicate, duplicate,
            fixture.movie(3, watched: later), fixture.movie(4)
        ])
        let snapshot = ClubHomeSnapshotBuilder.build(input: input)
        #expect(snapshot.watchedMovieCount == 5)
        #expect(snapshot.undatedMovieCount == 1)
        #expect(snapshot.yearlyGoal.watchedCount == 4)
        let index = try reviewIndex(input)
        #expect(index.years[2026]?.filmIDs == Set([fixture.uuid(1)]))
        #expect(index.futureFilmIDs == Set([fixture.uuid(3)]))
        #expect(index.undatedFilmIDs == Set([fixture.uuid(4)]))
    }

    private func reviewIndex(_ input: ClubHomeSnapshotInput) throws -> YearInReviewIndex {
        let scope = MovieTasteScope(context: input.context.writeContext, memberActivationID: fixture.uuid(98))
        let roster = input.context.personalRatingContext
        let source = YearInReviewSource(scope: scope, memberGroupID: roster.userGroupId,
            libraryRevision: 1, watched: input.movies, backlog: [], members: roster.members)
        let captured = try #require(source)
        return captured.index(calendar: YearInReviewCalendar(
            now: input.now, timeZone: input.timeZone, locale: Locale(identifier: "de_DE")))
    }
}
