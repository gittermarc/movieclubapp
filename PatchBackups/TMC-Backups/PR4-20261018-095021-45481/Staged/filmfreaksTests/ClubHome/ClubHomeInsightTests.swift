import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ClubHomeInsightTests {
    @Test func pairMinimumAndEmptyEvidenceStayIdenticalToStats() {
        let users = Fixture.users
        #expect(Fixture.build(movies: [], users: users) == nil)
        #expect(Fixture.build(movies: Fixture.movies(count: 2, scores: [7, 7]), users: users) == nil)

        let twins = Fixture.build(movies: Fixture.movies(count: 3, scores: [7, 7]), users: users)
        #expect(twins?.kind == .tasteTwins)
        #expect(twins?.sampleCount == 3)

        let friction = Fixture.build(movies: Fixture.movies(count: 3, scores: [7, 3]), users: users)
        #expect(friction?.kind == .frictionPair)
        #expect(friction?.sampleCount == 3)
    }

    @Test func allFiveCandidatesRetainExistingStatsMetricsAndSampleSizes() {
        let users = Fixture.users
        let movies = Fixture.movies(count: 4, scores: [7, 7, 4, 9])
        let stats = StatsSnapshotBuilder.computeTasteDynamics(
            movies: movies,
            users: users,
            displayedScore: { RatingCalculation.value(for: $0, displayMode: .fazitAverage) },
            reviewerKey: { "id:\($0.reviewerId!.uuidString.lowercased())" }
        )
        var kinds: Set<ClubHomeInsightKind> = []
        for offset in 0..<5 {
            let day = Fixture.calendar.date(byAdding: .day, value: offset, to: Fixture.now)!
            guard let insight = Fixture.build(movies: movies, users: users, now: day) else {
                Issue.record("Expected one insight for sufficient shared evidence")
                continue
            }
            kinds.insert(insight.kind)
            #expect(insight.sampleCount == 4)
            switch insight {
            case .tasteTwins(let value):
                #expect(value.firstReviewerName == stats.tasteTwins?.firstReviewerName)
                #expect(value.secondReviewerName == stats.tasteTwins?.secondReviewerName)
                #expect(value.averageDifference == stats.tasteTwins?.averageDifference)
            case .frictionPair(let value):
                #expect(value.firstReviewerName == stats.frictionPair?.firstReviewerName)
                #expect(value.secondReviewerName == stats.frictionPair?.secondReviewerName)
                #expect(value.averageDifference == stats.frictionPair?.averageDifference)
            case .strictestReviewer(let value):
                #expect(value.reviewerName == stats.strictestReviewer?.reviewerName)
                #expect(value.averageBias == stats.strictestReviewer?.averageBias)
            case .mostGenerousReviewer(let value):
                #expect(value.reviewerName == stats.mostGenerousReviewer?.reviewerName)
                #expect(value.averageBias == stats.mostGenerousReviewer?.averageBias)
            case .hotTakeReviewer(let value):
                #expect(value.reviewerName == stats.hotTakeReviewer?.reviewerName)
                #expect(value.hotTakeCount == stats.hotTakeReviewer?.hotTakeCount)
                #expect(value.hotTakeRate == stats.hotTakeReviewer?.hotTakeRate)
                #expect(value.averageAbsoluteDeviation == stats.hotTakeReviewer?.averageAbsoluteDeviation)
            }
        }
        #expect(kinds == Set(ClubHomeInsightKind.allCases))
    }

    @Test func reviewerCandidatesKeepFourComparisonMinimum() {
        let movies = Fixture.movies(count: 3, scores: [7, 7, 4, 9])
        for offset in 0..<5 {
            let day = Fixture.calendar.date(byAdding: .day, value: offset, to: Fixture.now)!
            let insight = Fixture.build(movies: movies, users: Fixture.users, now: day)
            #expect(insight?.kind == .tasteTwins || insight?.kind == .frictionPair)
            #expect(insight?.sampleCount == 3)
        }
    }

    @Test func repeatedBuildsWithinOneLocalDayKeepExactlyTheSameInsight() {
        let movies = Fixture.movies(count: 4, scores: [7, 7, 4, 9])
        let morning = Fixture.date("2026-10-18T00:01:00Z")
        let evening = Fixture.date("2026-10-18T23:59:00Z")
        let expected = Fixture.build(movies: movies, users: Fixture.users, now: morning)
        for _ in 0..<20 {
            #expect(Fixture.build(movies: movies, users: Fixture.users, now: evening) == expected)
        }
    }

    @Test func dailyRotationHasAKnownStableReferenceAcrossProcessLaunches() {
        let movies = Fixture.movies(count: 4, scores: [7, 7, 4, 9])
        let reference = Fixture.date("1970-01-01T12:00:00Z")
        for (offset, kind) in ClubHomeInsightKind.allCases.enumerated() {
            let day = Fixture.calendar.date(byAdding: .day, value: offset, to: reference)!
            #expect(Fixture.build(movies: movies, users: Fixture.users, now: day)?.kind == kind)
        }
    }

    @Test func daySelectionUsesInjectedTimeZoneAcrossYearBoundary() {
        let movies = Fixture.movies(count: 4, scores: [7, 7, 4, 9])
        let before = Fixture.date("2026-12-31T22:59:59Z")
        let after = Fixture.date("2026-12-31T23:00:00Z")
        let berlin = TimeZone(identifier: "Europe/Berlin")!
        let previous = Fixture.build(movies: movies, users: Fixture.users, now: before, timeZone: berlin)
        let next = Fixture.build(movies: movies, users: Fixture.users, now: after, timeZone: berlin)
        #expect(previous?.kind != next?.kind)
        #expect(Fixture.build(movies: movies, users: Fixture.users, now: before) ==
                Fixture.build(movies: movies, users: Fixture.users, now: after))
    }

    @Test func repeatedHourAtDSTBoundaryRemainsTheSameLocalDay() {
        let movies = Fixture.movies(count: 4, scores: [7, 7, 4, 9])
        let firstHour = Fixture.date("2026-10-25T00:30:00Z")
        let secondHour = Fixture.date("2026-10-25T01:30:00Z")
        let berlin = TimeZone(identifier: "Europe/Berlin")!
        #expect(Fixture.build(movies: movies, users: Fixture.users, now: firstHour, timeZone: berlin) ==
                Fixture.build(movies: movies, users: Fixture.users, now: secondHour, timeZone: berlin))
    }

    @Test func configuredRatingDisplayModeIsPassedToExistingCalculation() {
        var movies = Fixture.movies(count: 3, scores: [7, 3])
        for index in movies.indices {
            movies[index].ratings = movies[index].ratings.map {
                var rating = $0
                rating.scores = [.action: 3]
                return rating
            }
        }
        #expect(Fixture.build(movies: movies, users: Fixture.users, mode: .fazitAverage)?.kind == .frictionPair)
        #expect(Fixture.build(movies: movies, users: Fixture.users, mode: .ratingAverage)?.kind == .tasteTwins)
    }

    @Test func newerTextContributionRemovesOlderNumericComparisonEvidence() {
        var movies = Fixture.movies(count: 3, scores: [7, 7])
        for index in movies.indices {
            movies[index].ratings.append(Rating(
                reviewerId: Fixture.users[1].id,
                reviewerName: Fixture.users[1].name,
                scores: [:],
                comment: "Nur mein Text",
                updatedAt: Fixture.now.addingTimeInterval(1)
            ))
        }
        #expect(Fixture.build(movies: movies, users: Fixture.users) == nil)
    }

    @Test func legacyNamesUseTheSameCurrentMemberIdentityAsStats() {
        var movies = Fixture.movies(count: 3, scores: [7, 7])
        for index in movies.indices {
            movies[index].ratings[1].reviewerId = nil
            movies[index].ratings[1].reviewerName = "  BOB  "
        }
        let insight = Fixture.build(movies: movies, users: Fixture.users)
        guard let insight, case .tasteTwins(let pair) = insight else {
            Issue.record("Expected the existing legacy reviewer mapping")
            return
        }
        #expect(pair.firstReviewerName == "Alice")
        #expect(pair.secondReviewerName == "Bob")
        #expect(pair.sharedMoviesCount == 3)
    }

    @Test func projectionCanRunDetachedWithSendableOutputAndUnchangedInputs() async {
        let users = Fixture.users
        let movies = Fixture.movies(count: 4, scores: [7, 7, 4, 9])
        let originalMovies = movies
        let originalUsers = users
        let expected = Fixture.build(movies: movies, users: users)
        let result = await Task.detached {
            Fixture.build(movies: movies, users: users)
        }.value
        #expect(result == expected)
        #expect(movies == originalMovies)
        #expect(users == originalUsers)
    }
}

nonisolated private enum Fixture {
    static let timeZone = TimeZone(secondsFromGMT: 0)!
    static var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = timeZone
        return value
    }
    static var now: Date { date("2026-01-01T12:00:00Z") }
    static let users = [
        User(id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!, name: "Alice"),
        User(id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!, name: "Bob"),
        User(id: UUID(uuidString: "00000000-0000-0000-0000-000000000003")!, name: "Sam"),
        User(id: UUID(uuidString: "00000000-0000-0000-0000-000000000004")!, name: "Tina")
    ]

    static func date(_ value: String) -> Date {
        ISO8601DateFormatter().date(from: value)!
    }

    static func movies(count: Int, scores: [Int]) -> [Movie] {
        (0..<count).map { index in
            Movie(
                title: "Movie \(index)",
                year: "2026",
                ratings: scores.enumerated().map { memberIndex, score in
                    Rating(
                        reviewerId: users[memberIndex].id,
                        reviewerName: users[memberIndex].name,
                        scores: [:],
                        fazitScore: score,
                        updatedAt: now
                    )
                },
                watchedDate: now
            )
        }
    }

    static func build(
        movies: [Movie],
        users: [User],
        now: Date = Fixture.now,
        timeZone: TimeZone = Fixture.timeZone,
        mode: RatingDisplayMode = .fazitAverage
    ) -> ClubHomeInsight? {
        ClubHomeInsightBuilder.build(
            movies: movies,
            users: users,
            ratingDisplayMode: mode,
            now: now,
            calendar: calendar,
            timeZone: timeZone
        )
    }
}
