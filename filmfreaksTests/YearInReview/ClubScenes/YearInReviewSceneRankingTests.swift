import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewSceneRankingTests {
    private typealias Club = YearInReviewHistory
    private typealias Fixture = YearInReviewClubSceneFixture
    private typealias Scenes = YearInReviewClubScenes

    @Test func fiveWayTiesRetainTheFullCountAndOnlyTheReportsThreeExamples() throws {
        let names = ["Thriller", "Drama", "Action", "Komödie", "Abenteuer"]
        let rows = names.enumerated().map { index, name in
            Club.film(UInt8(31 + index), "Film \(index)", Club.now,
                      [Club.row(80, Club.a, 6), Club.row(81, Club.b, 8)], genre: name)
        }
        let scenes = try Fixture(rows).scenes
        let reversed = try Fixture(Array(rows.reversed())).scenes
        #expect(scenes == reversed)
        #expect(scenes.disputeCount == 5 && scenes.awardCount == 5 && scenes.genreCount == 5)
        let ids = [Club.id(31), Club.id(32), Club.id(33)]
        #expect(scenes.disputes.map(\.film.id) == ids)
        #expect(scenes.awards.map(\.film.id) == ids)
        #expect(scenes.genres.map(\.id) == [12, 18, 28])
        #expect(scenes.disputes.map(\.deviation) == [1, 1, 1])
        #expect(scenes.awards.map(\.rating.value) == [7, 7, 7])
        #expect(scenes.choices(solutionIndex: 1).isEmpty)
    }

    @Test func theYearBeforeCanHaveTiedAwardsAndTiedDisputesWithoutGenres() throws {
        let scenes = try Fixture(year: 2025).scenes
        #expect(scenes.awards.map(\.film.title) == ["Deich", "Sand", "Strand"])
        #expect(scenes.disputes.map(\.film.title) == ["Deich", "Strand"])
        #expect(scenes.choices(solutionIndex: 2).isEmpty && scenes.genres.isEmpty)
    }

    @Test func roundingToTheSameTenthDoesNotCreateATieOrChangeTheWinners() throws {
        let six: [RatingCriterion: Int] = [
            .music: 2, .action: 1, .humor: 1, .emotion: 1, .suspense: 1, .ambition: 1
        ]
        var seven = six
        seven[.erotic] = 1
        let low = Club.film(30, "145/21", Club.now, [
            Club.row(80, Club.a, nil, criteria: [.music: 3]), Club.row(81, Club.b, nil, criteria: seven)
        ])
        let high = Club.film(31, "125/18", Club.now, [
            Club.row(82, Club.a, nil, criteria: [.music: 3]), Club.row(83, Club.b, nil, criteria: six)
        ])
        let fixture = try Fixture([high, low])
        let first = try #require(fixture.index.films[low.id])
        let lesser = try #require(YearInReviewFilmEvidence(first).rating)
        let award = try #require(fixture.scenes.awards.first)
        #expect((lesser.value * 10).rounded() == (award.rating.value * 10).rounded())
        #expect(lesser.value < award.rating.value && award.film.id == high.id)
        #expect(fixture.scenes.awardCount == 1 && fixture.scenes.disputeCount == 1)
        #expect(fixture.scenes.disputes.first?.film.id == low.id)
    }

    @Test func anotherScopeRevisionCalendarOrComparisonCannotSupplyPresentationFacts() throws {
        let own = try Fixture()
        let other = try Club.source(groupID: "other")
        let updated = YearInReviewSource(scope: own.source.scope, memberGroupID: Club.group, libraryRevision: 8,
                                         watched: Club.watched, backlog: [], members: Club.members)
        let newer = try #require(updated)
        let older = try Fixture(year: 2025)
        let previous = try #require(YearInReviewClubCalculator.calculate(index: own.index, year: 2026,
                                                                         period: .previous))
        for source in [other, newer] {
            let mismatch = Scenes.make(index: own.index, report: own.report, calendar: own.calendar,
                                       source: source, checkpoint: {})
            #expect(mismatch == nil)
        }
        let wrongCalendar = Scenes.make(index: own.index, report: own.report, calendar: older.calendar,
                                        source: own.source, checkpoint: {})
        var oldRows = Club.watched
        oldRows[1].title = "Alter Titel"
        let changed = try Fixture(oldRows)
        let staleLabels = Scenes.make(index: own.index, report: own.report, calendar: changed.calendar,
                                      source: own.source, checkpoint: {})
        let comparison = Scenes.make(index: own.index, report: previous, calendar: older.calendar,
                                     source: own.source, checkpoint: {})
        #expect(wrongCalendar == nil && staleLabels == nil && comparison == nil)
    }

    @Test func cancellationInterruptsProjectionAndAlternativeSelection() throws {
        let fixture = try Fixture()
        var steps = 0
        do {
            _ = try Scenes.make(index: fixture.index, report: fixture.report, calendar: fixture.calendar,
                                source: fixture.source) {
                steps += 1
                if steps == 4 { throw CancellationError() }
            }
            Issue.record("Abgebrochene Projektion hat Szenen freigegeben.")
        } catch is CancellationError {
            #expect(steps == 4)
        }
        let winner = try #require(fixture.scenes.disputes.first)
        let alternatives = fixture.calendar.opening.filter { $0.id != winner.film.id }
        var visits = 0
        do {
            _ = try YearInReviewQuizPair.select(for: winner.film, candidates: alternatives, source: fixture.source) {
                visits += 1
                if visits == alternatives.count + 1 { throw CancellationError() }
            }
            Issue.record("Abgebrochene Motivauswahl hat ein Rätsel freigegeben.")
        } catch is CancellationError {
            #expect(visits == alternatives.count + 1)
        }
    }
}
