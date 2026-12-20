#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportScopeTests {
    private typealias Fixture = CollectionExportProjectionFixture
    private typealias Club = YearInReviewHistory

    @Test func missingDecisionBlocksEvenEmptyBacklogAndMissingProfileBeforeProjection() async throws {
        let empty = try await Fixture.inventory(selected: nil, backlog: [])
        let full = try await Fixture.inventory(selected: nil)
        for inventory in [empty, full] {
            for movies in [CollectionExportMovies.backlog, .both] {
                for ratings in [CollectionExportRatings.mine, .all] {
                    let unresolved = CollectionExportOptions(movies: movies, ratings: ratings, comments: true)
                    let failure = try await Fixture.failure(inventory, options: unresolved)
                    #expect(failure == .backlogDecisionRequired)
                }
            }
        }
    }

    @Test func onlyPersonalScopeNeedsAnUnambiguousCurrentProfile() async throws {
        let scenarios: [(User?, [User])] = [
            (nil, Club.members), (Club.a, []), (Club.a, [Club.b]), (Club.a, [Club.a, Club.a])
        ]
        for (selected, members) in scenarios {
            let inventory = try await Fixture.inventory(selected: selected, members: members)
            let mine = CollectionExportOptions(ratings: .mine, backlogDecision: .include)
            let failure = try await Fixture.failure(inventory, options: mine)
            #expect(failure == .profileRequired)
            let all = CollectionExportOptions(ratings: .all, backlogDecision: .include)
            let result = try await CollectionExportProjector.project(inventory, options: all, time: Fixture.time())
            #expect(result.document.films.flatMap(\.ratings).count == 20)
            #expect(!result.review.hasAmbiguousOwnRatings)
            if members.isEmpty {
                #expect(result.document.films.flatMap(\.ratings).compactMap(\.profileKey).isEmpty)
            }
            let reduced = CollectionExportOptions(movies: .backlog, ratings: .mine, backlogDecision: .exclude)
            let films = try await CollectionExportProjector.project(inventory, options: reduced, time: Fixture.time())
            #expect(films.document.selection.ratings == .none)
            #expect(films.review.reducedToFilmsOnly)
            #expect(films.review.excludedBacklogRatings)
            #expect(films.review.ratingCount == 0)
        }
    }

    @Test func listAndContributionMatrixAgreesWithHandCountedTotals() async throws {
        let inventory = try await Fixture.inventory()
        let time = try Fixture.time()
        let cases: [(CollectionExportMovies, CollectionExportRatings, CollectionExportBacklogDecision, Int, Int, Int)] = [
            (.both, .none, .undecided, 12, 0, 0), (.watched, .none, .undecided, 10, 0, 0),
            (.backlog, .none, .undecided, 2, 0, 0), (.watched, .mine, .undecided, 10, 8, 9),
            (.watched, .all, .undecided, 10, 9, 19), (.both, .all, .include, 12, 10, 20),
            (.both, .all, .exclude, 12, 9, 19), (.both, .mine, .include, 12, 8, 9),
            (.both, .mine, .exclude, 12, 8, 9), (.backlog, .all, .include, 2, 1, 1),
            (.backlog, .all, .exclude, 2, 0, 0), (.backlog, .mine, .include, 2, 0, 0),
            (.backlog, .mine, .exclude, 2, 0, 0)
        ]
        for (movies, ratings, decision, films, rated, rows) in cases {
            let options = CollectionExportOptions(movies: movies, ratings: ratings, backlogDecision: decision)
            let result = try await CollectionExportProjector.project(inventory, options: options, time: time)
            #expect(result.document.films.count == films)
            #expect(result.document.films.flatMap(\.ratings).count == rows)
            #expect(result.review.filmCount == films)
            #expect(result.review.filmsWithRatings == rated)
            #expect(result.review.ratingCount == rows)
            #expect(result.review.excludedBacklogRatings == (decision == .exclude))
            #expect(result.document.films.first?.filmKey == "F000001")
            if rows > 0 {
                #expect(result.document.films.flatMap(\.ratings).first?.ratingKey == "R000001")
            }
        }
    }

    @Test func skippedBacklogCannotChangeTheProjectionOrAnyReviewHint() async throws {
        let regular = try await Fixture.inventory()
        var altered = CollectionExportHistory.backlog
        altered[1].ratings = [Club.row(71, nil, nil, name: "A", comment: "Verdeckt"),
                              Club.row(72, nil, 7, name: "A")]
        let changed = try await Fixture.inventory(backlog: altered)
        for scope in [CollectionExportRatings.mine, .all] {
            let options = CollectionExportOptions(ratings: scope, backlogDecision: .exclude,
                                                  reviewerNames: true, comments: true)
            let first = try await CollectionExportProjector.project(regular, options: options, time: Fixture.time())
            let other = try await CollectionExportProjector.project(changed, options: options, time: Fixture.time())
            #expect(first == other)
            #expect(!other.review.hasAmbiguousOwnRatings)
            #expect(other.review.excludedBacklogRatings)
            #expect(other.document.films.last?.ratings.isEmpty == true)
        }
        let mine = CollectionExportOptions(movies: .backlog, ratings: .mine, backlogDecision: .include)
        let uncertain = try await CollectionExportProjector.project(changed, options: mine, time: Fixture.time())
        #expect(uncertain.review.hasAmbiguousOwnRatings)
        #expect(uncertain.review.ratingCount == 0)
        altered[1].ratings = [Club.row(73, Club.a, 7)]
        let clear = try await Fixture.inventory(backlog: altered)
        let included = try await CollectionExportProjector.project(clear, options: mine, time: Fixture.time())
        #expect(included.review.ratingCount == 1)
        #expect(included.document.films.last?.ratings.first?.profileKey == "P000001")
        #expect(included.document.films.last?.ratings.first?.fazitScore == 7)
        #expect(!included.review.hasAmbiguousOwnRatings)
    }
}
#endif
