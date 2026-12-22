import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewMemoryChoiceTests {
    private typealias Club = YearInReviewHistory
    private typealias Fixture = YearInReviewPersonalSceneFixture

    @Test func septemberUsesTheActualGapAndTheWinningPersonalVerdict() async throws {
        let fixture = try await Fixture()
        let report = fixture.snapshot.report
        #expect(report.filmCount == 4 && report.numericCount == 3)
        #expect(report.average == 23.0 / 3.0)
        #expect(fixture.index.films[Club.id(14)]?.contributions[Club.a.id]?.source == .unscored)
        let scenes = fixture.scenes
        #expect(scenes.gapCount == 1 && scenes.awardCount == 1)
        let memory = try #require(scenes.gaps.first)
        #expect(memory.film.title == "Hafen" && memory.film.day == 2 && memory.film.month == 3)
        #expect(memory.gap.value == 6 && memory.gap.otherAverage == 9)
        #expect(memory.gap.otherCount == 2 && memory.gap.difference == -3)
        #expect(memory.source == .fazit && scenes.choices(solutionIndex: 1) == [5, 6, 7])
        let award = try #require(scenes.awards.first)
        #expect(award.film.title == "Flut" && award.film.day == 9)
        #expect(award.score.source == .fazit && award.score.value == 9)
        #expect(scenes.twinCount == 1 && report.eligiblePeerCount == 1)
        let twin = try #require(scenes.twins.first)
        #expect(twin.name == "B" && twin.peer.memberID == Club.b.id)
        #expect(twin.peer.sharedFilmCount == 3 && twin.peer.averageDifference == 4.0 / 3.0)
    }

    @Test func everyPlayableVerdictHasExactlyOneSolutionAtEachPosition() async throws {
        for value in 1..<11 {
            let other = value == 1 ? 10 : 1
            let rows = [Club.row(90, Club.a, value), Club.row(91, Club.b, other)]
            let movie = Club.film(UInt8(30 + value), "Film", Club.now, rows)
            let data = try await Fixture([movie, Club.watched[2]])
            let gap = try #require(data.scenes.gaps.first)
            #expect(gap.gap.otherCount == 1 && gap.gap.otherAverage == Double(other))
            for position in 0..<3 {
                let choices = data.scenes.choices(solutionIndex: position)
                try #require(choices.count == 3)
                #expect(choices[position] == value)
                #expect(Set(choices).count == 3)
                #expect(choices.allSatisfy { $0 >= 1 && $0 <= 10 })
                #expect(choices == data.scenes.choices(solutionIndex: position))
            }
            #expect(data.scenes.choices(solutionIndex: -1).isEmpty)
            #expect(data.scenes.choices(solutionIndex: 3).isEmpty)
        }
    }

    @Test func criteriaStayComputedEvenWhenTheResultLooksLikeAVerdict() async throws {
        let data = try await Fixture(member: Club.b)
        let memory = try #require(data.scenes.gaps.first)
        #expect(memory.film.title == "Brücke" && memory.source == .criteria)
        #expect(memory.gap.value == 10 && memory.gap.difference == 2)
        #expect(data.scenes.awards.first?.score.source == .criteria)
        #expect(data.scenes.choices(solutionIndex: 0).isEmpty)
        let movie = Club.film(30, "Drittel", Club.now, [
            Club.row(90, Club.a, nil, criteria: [.music: 1]), Club.row(91, Club.b, 8)
        ])
        let fractional = try await Fixture([movie, Club.watched[2]])
        let example = try #require(fractional.scenes.gaps.first)
        #expect(example.gap.value == 1.0 / 3.0 * 10.0 && example.source == .criteria)
        #expect(fractional.scenes.choices(solutionIndex: 1).isEmpty)
    }

    @Test func storedOutliersAreNotClampedAndZeroIsNeverOffered() async throws {
        for raw in [-3, 0, 11] {
            let movie = Club.film(30, "Archiv", Club.now, [
                Club.row(90, Club.a, raw), Club.row(91, Club.b, 5)
            ])
            let fixture = try await Fixture([movie, Club.watched[2]])
            let example = try #require(fixture.scenes.gaps.first)
            #expect(example.gap.value == Double(raw))
            #expect(fixture.scenes.choices(solutionIndex: 2).isEmpty)
        }
        let empty = Club.film(31, "Leer", Club.now, [
            Club.row(92, Club.a, nil, criteria: [.music: 0]), Club.row(93, Club.b, 9)
        ])
        let data = try await Fixture([empty])
        #expect(data.snapshot.report.numericCount == 0 && data.scenes.awardCount == 0)
    }

    @Test func anUntitledGapKeepsItsEvidenceButNeverPretendsToKnowTheTitle() async throws {
        var movies = Club.watched
        movies[1].title = " \n"
        let fixture = try await Fixture(movies)
        #expect(fixture.scenes.gaps.first?.film.title == "Film ohne Titel")
        #expect(fixture.scenes.gaps.first?.gap.value == 6)
        #expect(fixture.scenes.choices(solutionIndex: 1).isEmpty)
    }
}
