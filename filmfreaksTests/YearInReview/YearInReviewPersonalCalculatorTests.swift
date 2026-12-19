import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewPersonalCalculatorTests {
    private typealias Club = YearInReviewHistory
    private typealias Calculator = YearInReviewPersonalCalculator

    @Test func personalHistoryKeepsContributionsAndNumericDenominatorsSeparate() async throws {
        let index = try Club.source().index(calendar: Club.calendar)
        let id = Club.a.id
        let result = await Task.detached {
            YearInReviewPersonalCalculator.calculate(index: index, year: 2026, memberID: id)
        }.value
        let a = try #require(result)
        #expect(a.scope == index.scope)
        #expect(a.libraryRevision == 7)
        #expect(a.memberID == id)
        #expect(a.ruleVersion == 1)
        #expect(a.period == .selected)
        #expect(a.year == 2026)
        #expect(a.range.lowerBound == Club.instant("2026-01-01T00:00:00Z"))
        #expect(a.range.upperBound == Club.instant("2026-10-01T00:00:00Z"))
        // Brücke, Hafen, Flut and Nebel. The later text for Nebel replaces a 9.
        #expect(a.filmCount == 4)
        #expect(a.numericCount == 3)
        #expect(a.scoreSum == 23)
        #expect(a.average == 23.0 / 3.0)
        #expect(a.busiestMonths.examples == [YearInReviewFrequency(id: 3, filmCount: 3)])
        #expect(a.bestRated.count == 1)
        #expect(a.bestRated.examples == [YearInReviewPersonalScore(filmID: Club.id(13), value: 9, source: .fazit)])
        #expect(a.comparableFilmCount == 3)
        #expect(a.largestGap.count == 1)
        let gap = try #require(a.largestGap.examples.first)
        #expect(gap.filmID == Club.id(12))
        #expect(gap.value == 6)
        #expect(gap.otherCount == 2)
        #expect(gap.otherAverage == 9)
        #expect(gap.difference == -3)
        #expect(a.eligiblePeerCount == 1)
        #expect(a.mostSimilar.count == 1)
        let peer = try #require(a.mostSimilar.examples.first)
        #expect(peer.memberID == Club.b.id)
        #expect(peer.sharedFilmCount == 3)
        #expect(peer.averageDifference == 4.0 / 3.0)
        #expect(a.peerIDs == [Club.b.id])
        #expect(a.filmIDs == [Club.id(12), Club.id(13)])
    }

    @Test func criteriaAndTextHaveDifferentEffectsForTheOtherTwoMembers() throws {
        let index = try Club.source().index(calendar: Club.calendar)
        let b = try #require(Calculator.calculate(index: index, year: 2026, memberID: Club.b.id))
        // Two three-star criteria give Brücke a 10. The undated 4 is outside this year.
        #expect(b.filmCount == 3)
        #expect(b.numericCount == 3)
        #expect(b.scoreSum == 27)
        #expect(b.average == 9)
        #expect(b.bestRated.examples == [YearInReviewPersonalScore(filmID: Club.id(11), value: 10, source: .criteria)])
        #expect(b.largestGap.examples.first?.otherCount == 1)
        #expect(b.largestGap.examples.first?.difference == 2)

        let c = try #require(Calculator.calculate(index: index, year: 2026, memberID: Club.c.id))
        #expect(c.filmCount == 3)
        #expect(c.numericCount == 2)
        #expect(c.scoreSum == 19)
        #expect(c.average == 9.5)
        #expect(c.busiestMonths.examples == [YearInReviewFrequency(id: 3, filmCount: 2)])
        #expect(c.genres.filmCount == 3)
        #expect(c.genres.mostFrequent.examples == [YearInReviewFrequency(id: 53, filmCount: 2)])
        #expect(c.comparableFilmCount == 2)
        #expect(c.largestGap.examples.first?.difference == 3)
        #expect(c.eligiblePeerCount == 0)
        #expect(c.mostSimilar.count == 0)
    }

    @Test func selectedPastYearIncludesDecemberAndRespectsTheSeparateCutoffSlice() throws {
        let index = try Club.source().index(calendar: Club.calendar)
        let full = try #require(Calculator.calculate(index: index, year: 2025, memberID: Club.a.id))
        #expect(full.filmCount == 4)
        #expect(full.numericCount == 4)
        #expect(full.scoreSum == 26)
        #expect(full.average == 6.5)
        #expect(full.busiestMonths.count == 4)
        #expect(full.busiestMonths.examples.map(\.id) == [2, 5, 9])
        #expect(full.bestRated.examples.first?.filmID == Club.id(23))
        let earlier = try #require(Calculator.calculate(
            index: index, year: 2026, memberID: Club.a.id, period: .previous))
        #expect(earlier.year == 2025)
        #expect(earlier.range.upperBound == Club.instant("2025-10-01T00:00:00Z"))
        #expect(earlier.filmCount == 3)
        #expect(earlier.numericCount == 3)
        #expect(earlier.scoreSum == 21)
        #expect(earlier.average == 7)
        #expect(earlier.largestGap.examples.map(\.difference) == [-2, 2])
        #expect(earlier.mostSimilar.examples.first?.averageDifference == 4.0 / 3.0)
    }

    @Test func cancelledCalculationCannotReturnPartialHighlights() throws {
        let index = try Club.source().index(calendar: Club.calendar)
        var steps = 0
        do {
            _ = try Calculator.calculate(index: index, year: 2026, memberID: Club.a.id) {
                steps += 1
                if steps == 3 { throw CancellationError() }
            }
            Issue.record("A cancelled personal report must not be returned.")
        } catch is CancellationError {
            #expect(steps == 3)
        }
    }
}
