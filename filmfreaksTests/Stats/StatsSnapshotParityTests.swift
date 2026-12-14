import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct StatsSnapshotParityTests {
    private typealias Fixture = StatsRatingRegressionFixtures

    @Test(arguments: RatingDisplayMode.allCases)
    func profileTotalsFollowFirstNameMatchAndExplicitIDs(mode: RatingDisplayMode) {
        let alice = Fixture.users[0]
        let renamed = User(id: Fixture.users[1].id, name: " ALICE ")
        let unnamed = User(id: Fixture.users[2].id, name: "\t")
        let outsider = Fixture.users[3]
        let legacy = Rating(reviewerName: " alice\n", scores: [.music: 1], fazitScore: 8)
        let byID = Fixture.rating(user: 1, scores: [.music: 3])
        let text = Fixture.rating(user: 0, comment: "Nur Text")
        let anonymous = Rating(reviewerName: " ", scores: [:], fazitScore: 4)
        let knownID = Fixture.rating(user: 2, scores: [.action: 2])
        let foreign = Rating(reviewerId: outsider.id, reviewerName: "Alice", scores: [.action: 3])
        let guest = Rating(reviewerName: " Gast ", scores: [:], comment: "Ein Gastbeitrag")
        let ratings = [legacy, byID, text, anonymous, knownID, foreign, guest]
        var first = Fixture.movie(title: "Erster Eintrag", ratings: ratings)
        first.watchedLocation = " Kino "
        var repeated = first
        repeated.title = "Weitere Beiträge"
        repeated.ratings = [byID, legacy]
        var empty = Fixture.movie(title: "Offen", ratings: [])
        empty.watchedLocation = "Kino"
        var undated = first
        undated.watchedDate = nil
        let elsewhere = Fixture.movie(ratings: [Fixture.rating(user: 4, fazit: 10)])

        func key(_ user: User) -> String { "id:\(user.id.uuidString.lowercased())" }
        let active: Set<String> = [key(alice), key(renamed), key(unnamed), key(outsider), "name:", "name:gast"]
        let members: Set<String> = [key(alice), key(renamed), key(unnamed), "name:alice"]
        let expected = [first, repeated, empty]
        let allScores = (ratings + repeated.ratings).compactMap { RatingCalculation.value(for: $0, displayMode: mode) }

        for users in [[alice, renamed, unnamed], [renamed, alice, unnamed]] {
            let result = StatsSnapshotBuilder.computeSnapshot(
                movies: [first, elsewhere, repeated, undated, empty], users: users,
                ratingDisplayMode: mode, selectedRange: .all, selectedLocationFilter: "Kino"
            )
            #expect(result.filteredMovies == expected)
            #expect(result.activeReviewerKeysSet == active)
            #expect(result.activeReviewersCount == active.count)
            #expect(result.memberKeysSet == members)
            #expect(result.moviesRatedByAllActiveMembersCount == 1)
            #expect(result.moviesRatedByAllMembersCount == 0)
            #expect(result.ratedMoviesCount == 2)
            #expect(result.unratedMoviesCount == 1)
            #expect(result.totalRatingsCount == 9)
            #expect(result.numericRatingsCount == allScores.count)
            #expect(result.overallAverageRating == RatingCalculation.average(allScores))
            #expect(result.monthTrends.first?.averageRating == result.overallAverageRating)
            let ranked = mode == .ratingAverage ? [first, repeated] : [repeated, first]
            let groupValues = ranked.compactMap { $0.groupAverage(for: mode) }
            #expect(result.topRatedHighlights.map(\.movie) == ranked)
            #expect(result.topRatedHighlights.map(\.value) == groupValues)

            // Both rows share a film ID. Count that film once per profile and retain every contribution.
            let matches: [UUID: [Rating]] = [
                alice.id: users[0].id == alice.id ? [legacy, text, legacy] : [text],
                renamed.id: users[0].id == renamed.id ? [legacy, byID, byID, legacy] : [byID, byID],
                unnamed.id: [anonymous, knownID]
            ]
            #expect(result.userStatsByUserId.count == matches.count)
            for (id, contributions) in matches {
                let values = contributions.compactMap { RatingCalculation.value(for: $0, displayMode: mode) }
                let stats = StatsUserStats(movieCount: 1, ratingsCount: contributions.count,
                    averageRating: RatingCalculation.average(values), numericRatingsCount: values.count)
                #expect(result.userStatsByUserId[id] == stats)
            }
        }
    }

    @Test func lateGuestChangesActiveCoverageButKeepsMemberCoverageAndOrdering() {
        let member = User(id: Fixture.users[0].id, name: "")
        let rating = Fixture.rating(user: 0, scores: [.music: 3])
        let guest = Rating(reviewerName: "Gast", scores: [:], comment: "Gesehen")
        let recent = Fixture.movie(title: "Neu", ratings: [rating])
        var earlier = Fixture.movie(title: "Alt", ratings: [rating, guest])
        earlier.watchedDate = Date(timeIntervalSince1970: 1_735_732_800)
        let snapshot = StatsSnapshotBuilder.computeSnapshot(
            movies: [recent, earlier], users: [member], ratingDisplayMode: .ratingAverage,
            selectedRange: .all, selectedLocationFilter: nil
        )
        #expect(snapshot.moviesRatedByAllMembersCount == 2)
        #expect(snapshot.moviesRatedByAllActiveMembersCount == 1)
        #expect(snapshot.userStatsByUserId[member.id]?.movieCount == 2)
        #expect(snapshot.topRatedHighlights.map(\.movie.title) == ["Neu", "Alt"])
        let months = snapshot.monthTrends.map(\.monthStart)
        #expect(months.count == 2)
        #expect(months == months.sorted())
        let descending = snapshot.moviesPerMonth.map { $0.date }
        #expect(descending == Array(months.reversed()))
    }

    @Test func criterionValuesUseLatestPerReviewerIncludingTiesAndText() {
        let date = Date(timeIntervalSince1970: 200)
        var old = Fixture.rating(user: 0, scores: [.music: 1, .humor: 3])
        old.updatedAt = date.addingTimeInterval(-1)
        let newest = Rating(reviewerName: " ALICE ", scores: [.music: 3, .humor: 2], updatedAt: date)
        let bob = Fixture.rating(user: 1, scores: [.music: 1, .humor: 1])
        var replaced = Fixture.rating(user: 2, scores: [.music: 3, .humor: 3])
        replaced.updatedAt = date
        var text = Fixture.rating(user: 2, comment: "Ohne Zahl")
        text.updatedAt = date
        let films = (0..<4).map { index in
            Fixture.movie(title: "Film \(index)", ratings: [newest, old, bob, replaced, text])
        }
        let result = Fixture.snapshot(films)
        #expect(result.totalRatingsCount == 20)
        #expect(result.numericRatingsCount == 16)
        let inactive = StatsUserStats(movieCount: 0, ratingsCount: 0, averageRating: nil)
        #expect(result.userStatsByUserId[Fixture.users[3].id] == inactive)
        #expect(result.strongestCriterion == StatsCriterionAverageInsight(criterion: .music, averageScore: 2, ratingsCount: 8))
        #expect(result.weakestCriterion == StatsCriterionAverageInsight(criterion: .humor, averageScore: 1.5, ratingsCount: 8))
        #expect(result.mostControversialCriterion?.criterion == .music)
        #expect(result.mostControversialCriterion?.ratingsCount == 8)
        #expect(result.mostControversialCriterion?.standardDeviation == 1)
        #expect(result.criterionReviewerHighlight?.reviewerName == "Alice")
        #expect(result.criterionReviewerHighlight?.ratingsCount == 4)
        #expect(result.frictionPair?.sharedMoviesCount == 4)
        #expect(Fixture.equals(result.frictionPair?.averageDifference, 5))
    }
}
