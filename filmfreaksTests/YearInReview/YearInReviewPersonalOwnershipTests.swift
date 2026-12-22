import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewPersonalOwnershipTests {
    private typealias Club = YearInReviewHistory
    private typealias Calculator = YearInReviewPersonalCalculator

    @Test func missingOrAmbiguousMemberAndUnavailableYearCannotProduceAReport() throws {
        let duplicate = User(id: Club.a.id, name: "Andere Person")
        let double = try Club.source(members: [Club.a, duplicate, Club.b]).index(calendar: Club.calendar)
        let removed = try Club.source(members: [Club.b, Club.c]).index(calendar: Club.calendar)
        let empty = try Club.source(members: []).index(calendar: Club.calendar)
        for index in [double, removed, empty] {
            #expect(Calculator.calculate(index: index, year: 2026, memberID: Club.a.id) == nil)
        }
        let current = try Club.source().index(calendar: Club.calendar)
        #expect(Calculator.calculate(index: current, year: 2024, memberID: Club.a.id) == nil)
        #expect(Calculator.calculate(index: current, year: 2027, memberID: Club.a.id) == nil)
        #expect(Calculator.calculate(index: current, year: 2026, memberID: Club.id(99)) == nil)
    }

    @Test func aNamesakeBlocksLegacyOwnershipButNotTheIdentifiedContribution() async throws {
        let other = User(id: Club.id(6), name: " a ")
        let former = User(id: Club.id(7), name: "A")
        let movies = [
            Club.film(30, "Ohne ID", Club.now, [Club.row(80, nil, 10, name: "A")]),
            Club.film(31, "Mit ID", Club.now, [
                Club.row(81, Club.a, 5, name: "Früher"), Club.row(82, other, 8),
                Club.row(83, former, 9)
            ]),
            Club.film(32, "Ehemalig", Club.now, [Club.row(84, former, 10)])
        ]
        let shared = try Club.source(movies, members: [Club.a, other]).index(calendar: Club.calendar)
        let a = try #require(Calculator.calculate(index: shared, year: 2026, memberID: Club.a.id))
        let namesake = try #require(Calculator.calculate(index: shared, year: 2026, memberID: other.id))
        #expect(a.filmCount == 1)
        #expect(a.scoreSum == 5)
        #expect(a.largestGap.examples.first?.otherCount == 1)
        #expect(a.largestGap.examples.first?.difference == -3)
        #expect(namesake.filmCount == 1)
        #expect(namesake.scoreSum == 8)
        let personal = try await YearInReviewPersonalSceneFixture(movies, members: [Club.a, other])
        #expect(personal.scenes.gaps.isEmpty)
        #expect(personal.scenes.awards.map(\.film.title) == ["Mit ID"])
        #expect(personal.scenes.awards.first?.score.value == 5)

        let unique = try Club.source(movies, members: [Club.a]).index(calendar: Club.calendar)
        let restored = try #require(Calculator.calculate(index: unique, year: 2026, memberID: Club.a.id))
        #expect(restored.filmCount == 2)
        #expect(restored.numericCount == 2)
        #expect(restored.scoreSum == 15)
        #expect(restored.comparableFilmCount == 0)
    }

    @Test func noContributionTextAndOneNumberAreThreeDistinctStates() throws {
        let movie = Club.film(30, "Ein Film", Club.now, [
            Club.row(80, Club.a, 10, updated: Club.instant("2026-09-10T12:00:00Z")),
            Club.row(81, Club.a, nil, comment: "Jetzt nur Text", updated: Club.now),
            Club.row(82, Club.b, 7)
        ], genre: "Drama")
        let index = try Club.source([movie]).index(calendar: Club.calendar)
        let empty = try #require(Calculator.calculate(index: index, year: 2026, memberID: Club.c.id))
        #expect(empty.filmCount == 0)
        #expect(empty.numericCount == 0)
        #expect(empty.average == nil)
        #expect(empty.busiestMonths.count == 0)
        #expect(empty.genres.filmCount == 0)
        #expect(empty.filmIDs.isEmpty)

        let text = try #require(Calculator.calculate(index: index, year: 2026, memberID: Club.a.id))
        #expect(text.filmCount == 1)
        #expect(text.numericCount == 0)
        #expect(text.average == nil)
        #expect(text.busiestMonths.examples == [YearInReviewFrequency(id: 9, filmCount: 1)])
        #expect(text.genres.coveredFilmCount == 1)
        #expect(text.bestRated.count == 0)
        #expect(text.comparableFilmCount == 0)
        #expect(text.largestGap.count == 0)

        let single = try #require(Calculator.calculate(index: index, year: 2026, memberID: Club.b.id))
        #expect(single.filmCount == 1)
        #expect(single.numericCount == 1)
        #expect(single.average == 7)
        #expect(single.bestRated.examples.first?.filmID == movie.id)
        #expect(single.comparableFilmCount == 0)
        #expect(single.largestGap.count == 0)
        #expect(single.mostSimilar.count == 0)
    }

    @Test func profileSliceCannotRestoreAConflictOrAFutureOrUndatedContribution() throws {
        let a = Club.row(80, Club.a, 10)
        let conflict = Club.film(30, "Konflikt", Club.now, [a])
        var foreign = conflict
        foreign.groupId = "other"
        foreign.watchedDate = nil
        let backlog = Club.film(31, "Vorgemerkt", Club.now, [Club.row(81, Club.a, 9)])
        let future = Club.film(32, "Zukunft", Club.instant("2026-10-01T00:00:00Z"), [Club.row(82, Club.a, 8)])
        let undated = Club.film(33, "Ohne Datum", nil, [Club.row(83, Club.a, 7)])
        let valid = Club.film(34, "Heute", Club.instant("2026-09-30T23:59:59Z"), [Club.row(84, Club.a, 6)])
        let index = try Club.source([foreign, conflict, backlog, future, undated, valid],
                                    backlog: [backlog]).index(calendar: Club.calendar)
        let report = try #require(Calculator.calculate(index: index, year: 2026, memberID: Club.a.id))
        #expect(report.filmCount == 1)
        #expect(report.scoreSum == 6)
        #expect(report.filmIDs == [valid.id])
    }
}
