import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewSceneScoreTests {
    private typealias Club = YearInReviewHistory
    private typealias Fixture = YearInReviewClubSceneFixture

    @Test func theDisputeAndAwardKeepTheTwoDifferentDenominators() throws {
        let fixture = try Fixture()
        let scenes = fixture.scenes
        let question = scenes.choices(solutionIndex: 1)
        #expect(question.map(\.title) == ["Brücke", "Hafen", "Flut"])
        let bridge = try #require(fixture.index.films[Club.id(11)])
        let facts = YearInReviewFilmEvidence(bridge)
        #expect(facts.individualCount == 2 && facts.rating?.voteCount == 1)
        #expect(scenes.disputeCount == 1 && scenes.awardCount == 1)
        let dispute = try #require(scenes.disputes.first)
        #expect(dispute.film.title == "Hafen" && dispute.voteCount == 3)
        #expect(dispute.votes == [6, 8, 10])
        #expect(abs(dispute.deviation - (8.0 / 3.0).squareRoot()) < 1e-12)
        let award = try #require(scenes.awards.first)
        #expect(award.film.title == "Flut" && award.threeNines)
        #expect(award.rating == YearInReviewFilmRating(value: 9, voteCount: 3, source: .fazit))
        #expect(fixture.report.totals.average == 8.625)
        let editor = try YearInReviewCardFixture().clubEditor()
        #expect(editor.isSelected(.month) && editor.isSelected(.genre))
        #expect(!editor.isSelected(.title) && !editor.isSelected(.average))
    }

    @Test func anAverageOfNineIsNotThreeNines() throws {
        let film = Club.film(30, "Mitte", Club.now, [
            Club.row(80, Club.a, 10), Club.row(81, Club.b, 8), Club.row(82, Club.c, 9)
        ])
        let result = try Fixture([film]).scenes
        let award = try #require(result.awards.first)
        #expect(award.rating.value == 9 && award.rating.voteCount == 3)
        #expect(!award.threeNines)
        #expect(result.disputes.first?.votes == [8, 9, 10])
        #expect(result.choices(solutionIndex: 1).isEmpty)
    }

    @Test func threeFazitsExcludeCriteriaFromTheAwardButNotFromTheDispute() throws {
        let d = User(id: Club.id(4), name: "D")
        let film = Club.film(30, "Mischung", Club.now, [
            Club.row(80, Club.a, 9), Club.row(81, Club.b, 9), Club.row(82, Club.c, 9),
            Club.row(83, d, nil, criteria: [.action: 1, .music: 2])
        ])
        let result = try Fixture([film], members: Club.members + [d]).scenes
        let award = try #require(result.awards.first)
        #expect(award.rating == YearInReviewFilmRating(value: 9, voteCount: 3, source: .fazit))
        #expect(award.threeNines)
        #expect(result.disputes.first?.votes == [5, 9, 9, 9])
    }

    @Test func criteriaOnlyAndASingleFazitStayDistinctEvenWithTextContributions() throws {
        let criteria = Club.film(31, "Kriterien", Club.now, [
            Club.row(80, Club.a, nil, criteria: [.action: 3]),
            Club.row(81, Club.b, nil, criteria: [.action: 1, .music: 2]),
            Club.row(82, Club.c, nil, comment: "Text")
        ])
        let result = try Fixture([criteria]).scenes
        let award = try #require(result.awards.first)
        #expect(award.rating == YearInReviewFilmRating(value: 7.5, voteCount: 2, source: .criteria))
        #expect(result.disputes.first?.votes == [5, 10])
        let bridge = try Fixture([Club.watched[0]]).scenes
        #expect(bridge.awardCount == 0 && bridge.awards.isEmpty)
        #expect(bridge.disputes.first?.votes == [8, 10])
        #expect(bridge.choices(solutionIndex: 1).isEmpty)
    }

    @Test func onlySmallGroupsExposeTheFullSortedAnonymousSample() throws {
        let people = (0..<7).map { User(id: Club.id(UInt8(70 + $0)), name: "Person \($0)") }
        let rows = people.enumerated().map { Club.row(UInt8(80 + $0.offset), $0.element, 9 - $0.offset) }
        let small = Club.film(30, "Sechs", Club.now, Array(rows.prefix(6)))
        let large = Club.film(31, "Sieben", Club.now, rows)
        let six = try Fixture([small], members: people).scenes
        let seven = try Fixture([large], members: people).scenes
        #expect(six.disputes.first?.votes == [4, 5, 6, 7, 8, 9])
        let summary = try #require(seven.disputes.first)
        #expect(summary.voteCount == 7 && summary.votes.isEmpty && summary.deviation == 2)
    }

    @Test func noDisagreementIsShownWhenEveryVoteIsTheSame() throws {
        let two = Club.film(34, "Zwei", Club.now, [Club.row(90, Club.a, 9), Club.row(91, Club.b, 9)])
        let result = try Fixture([two])
        #expect(result.report.mostDivisive.reason == .noDisagreement)
        #expect(result.scenes.disputes.isEmpty && result.scenes.choices(solutionIndex: 1).isEmpty)
        #expect(result.scenes.awards.first?.threeNines == false)
        let none = try Fixture([]).scenes
        #expect(none.disputes.isEmpty && none.awards.isEmpty && none.genres.isEmpty)
    }
}
