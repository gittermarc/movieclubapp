import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct StatsViewModelTests {

    private let context = MovieRatingWriteContext(groupId: "stats-fixture", activationID: UUID())

    @Test func updateDeduplicatesUnchangedInputs() async throws {
        let buildCount = TestEventCounter()

        let viewModel = StatsViewModel(
            debounceNanos: 0,
            snapshotBuilder: { _ in
                buildCount.increment()
                var snapshot = StatsSnapshot.empty
                snapshot.totalRatingsCount = 1
                return snapshot
            },
            actorSorter: { actors, _ in actors }, popularityClient: .statsTestEmpty
        )

        let inputs = makeInputs()
        viewModel.update(inputs)
        try await dataSafetyEventually("The initial stats snapshot was not published.") {
            viewModel.snapshotContext == context && viewModel.snapshot.totalRatingsCount == 1
        }

        viewModel.update(inputs)
        #expect(buildCount.value == 1)
        #expect(viewModel.snapshot.totalRatingsCount == 1)
    }

    @Test func changingInputsTriggersAnotherBuild() async throws {
        let buildCount = TestEventCounter()

        let viewModel = StatsViewModel(
            debounceNanos: 0,
            snapshotBuilder: { inputs in
                buildCount.increment()
                var snapshot = StatsSnapshot.empty
                snapshot.totalRatingsCount = inputs.selectedRange == .all ? 1 : 2
                return snapshot
            },
            actorSorter: { actors, _ in actors }, popularityClient: .statsTestEmpty
        )

        viewModel.update(makeInputs(selectedRange: .all))
        try await dataSafetyEventually("The first stats input was not published.") {
            viewModel.snapshot.totalRatingsCount == 1
        }

        viewModel.update(makeInputs(selectedRange: .last30))
        try await dataSafetyEventually("The changed stats input was not published.") {
            viewModel.snapshot.totalRatingsCount == 2
        }

        #expect(buildCount.value == 2)
    }

    @Test func latestUpdateWinsWhenInputsChangeQuickly() async throws {
        let firstSnapshot = StatsSnapshot(
            moviesForCurrentTimeRange: [makeMovie(title: "First", day: 1)],
            filteredMovies: [makeMovie(title: "First", day: 1)],
            availableLocations: [],
            totalRatingsCount: 0,
            activeReviewersCount: 0,
            ratedMoviesCount: 0,
            ratingCoveragePercentText: "0%",
            memberKeysSet: [],
            activeReviewerKeysSet: [],
            unratedMoviesCount: 0,
            moviesRatedByAllActiveMembersCount: 0,
            moviesRatedByAllMembersCount: 0,
            overallAverageRating: nil,
            mostRecentWatchedDate: nil,
            monthTrends: [],
            moviesPerMonth: [],
            topRatedHighlights: [],
            controversialHighlights: [],
            criticGapEntries: [],
            criticGapGroupHigher: [],
            criticGapGroupLower: [],
            moviesByGenreRaw: [],
            actorsByCountRaw: [],
            moviesByLocation: [],
            suggestionsByUser: [],
            strongestCriterion: nil,
            weakestCriterion: nil,
            mostControversialCriterion: nil,
            criterionReviewerHighlight: nil,
            tasteTwins: nil,
            frictionPair: nil,
            strictestReviewer: nil,
            mostGenerousReviewer: nil,
            hotTakeReviewer: nil,
            safePick: nil,
            daringPick: nil,
            crowdPleaser: nil,
            bestAverageRatingSuggester: nil,
            bestHitRateSuggester: nil,
            mostControversialSuggester: nil,
            fastestToWatchSuggester: nil,
            userStatsByUserId: [:]
        )
        let secondSnapshot = StatsSnapshot(
            moviesForCurrentTimeRange: [makeMovie(title: "Second", day: 2)],
            filteredMovies: [makeMovie(title: "Second", day: 2)],
            availableLocations: [],
            totalRatingsCount: 0,
            activeReviewersCount: 0,
            ratedMoviesCount: 0,
            ratingCoveragePercentText: "0%",
            memberKeysSet: [],
            activeReviewerKeysSet: [],
            unratedMoviesCount: 0,
            moviesRatedByAllActiveMembersCount: 0,
            moviesRatedByAllMembersCount: 0,
            overallAverageRating: nil,
            mostRecentWatchedDate: nil,
            monthTrends: [],
            moviesPerMonth: [],
            topRatedHighlights: [],
            controversialHighlights: [],
            criticGapEntries: [],
            criticGapGroupHigher: [],
            criticGapGroupLower: [],
            moviesByGenreRaw: [],
            actorsByCountRaw: [],
            moviesByLocation: [],
            suggestionsByUser: [],
            strongestCriterion: nil,
            weakestCriterion: nil,
            mostControversialCriterion: nil,
            criterionReviewerHighlight: nil,
            tasteTwins: nil,
            frictionPair: nil,
            strictestReviewer: nil,
            mostGenerousReviewer: nil,
            hotTakeReviewer: nil,
            safePick: nil,
            daringPick: nil,
            crowdPleaser: nil,
            bestAverageRatingSuggester: nil,
            bestHitRateSuggester: nil,
            mostControversialSuggester: nil,
            fastestToWatchSuggester: nil,
            userStatsByUserId: [:]
        )

        let oldBuild = SnapshotBuildTestGate()
        defer { oldBuild.release() }
        let viewModel = StatsViewModel(
            debounceNanos: 0,
            snapshotBuilder: { inputs in
                if inputs.selectedRange == .all {
                    await oldBuild.wait()
                    return firstSnapshot
                }
                return secondSnapshot
            },
            actorSorter: { actors, _ in actors }, popularityClient: .statsTestEmpty
        )

        viewModel.update(makeInputs(selectedRange: .all))
        try await dataSafetyEventually("The old stats build did not reach its gate.") {
            oldBuild.isHolding
        }
        viewModel.update(makeInputs(selectedRange: .last30))
        try await dataSafetyEventually("The newer stats snapshot was not published.") {
            viewModel.snapshot.filteredMovies.map(\.title) == ["Second"]
        }
        oldBuild.release()
        try await dataSafetyEventually("The old stats build did not finish after release.") {
            oldBuild.hasFinished
        }

        #expect(viewModel.snapshot.filteredMovies.map(\.title) == ["Second"])
    }

    private func makeInputs(
        selectedRange: StatsTimeRange = .all,
        selectedLocationFilter: String? = nil,
        ratingDisplayMode: RatingDisplayMode = .ratingAverage
    ) -> StatsViewModel.Inputs {
        StatsViewModel.Inputs(
            movies: [makeMovie(title: "Arrival", day: 1, location: "Kino")],
            users: [User(name: "Marc")],
            ratingDisplayMode: ratingDisplayMode,
            selectedRange: selectedRange,
            selectedLocationFilter: selectedLocationFilter,
            context: context
        )
    }

    private func makeMovie(title: String, day: Int, location: String? = nil) -> Movie {
        Movie(
            title: title,
            year: "2026",
            watchedDate: makeDate(year: 2026, month: 4, day: day),
            watchedLocation: location
        )
    }

    private func makeDate(year: Int, month: Int, day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let components = DateComponents(
            calendar: calendar,
            timeZone: calendar.timeZone,
            year: year,
            month: month,
            day: day,
            hour: 12,
            minute: 0,
            second: 0
        )
        return calendar.date(from: components) ?? .distantPast
    }

}
