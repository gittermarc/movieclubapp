import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewPersonalRankingTests {
    private typealias Club = YearInReviewHistory
    private typealias Calculator = YearInReviewPersonalCalculator

    @Test func tiedNamesakesHaveIndependentFilmListsInCalendarOrder() async throws {
        var movies: [Movie] = []
        for key in UInt8(30)..<36 {
            var movie = Club.film(key, "Film \(key)", Club.now, [Club.row(90 + key, Club.a, 7)])
            let omitted = [1, 2, 3, 4, 0, 0][Int(key) - 30]
            movie.cast = [4, 3, 2, 1].filter { $0 != omitted }.map { CastMember(personId: $0, name: "Sam") }
            movies.append(movie)
        }
        let forward = try await YearInReviewCreditFixture(movies)
        let reverse = try await YearInReviewCreditFixture(Array(movies.reversed()))
        let credits = forward.result.credits
        #expect(credits == reverse.result.credits)
        #expect(credits.total(in: .cast) == 4 && credits.people(in: .cast).count == 3)
        #expect(credits.people(in: .cast).map(\.person.id) == [1, 2, 3])
        for row in credits.people(in: .cast) {
            let omitted = Club.id(29 + UInt8(row.person.id))
            let expected = movies.map(\.id).filter { $0 != omitted }
            #expect(row.person.name == "Sam" && row.person.filmCount == 5)
            #expect(row.films.map(\.id) == expected)
        }
    }

    @Test func tiedFilmsMonthsAndPeersKeepBoundedStableExamplesAndSignedEvidence() async throws {
        let d = User(id: Club.id(6), name: "D")
        let e = User(id: Club.id(7), name: "E")
        let peers = [e, Club.c, d, Club.b]
        let members = peers + [Club.a]
        var films: [Movie] = []
        for (position, month) in [9, 3, 7, 1, 6].enumerated() {
            let key = UInt8(position)
            let date = Club.instant("2026-0\(month)-01T12:00:00Z")
            var rows = [Club.row(80 + key, Club.a, 8)]
            for (offset, peer) in peers.enumerated() {
                let score = position.isMultiple(of: 2) ? 7 : 9
                rows.append(Club.row(90 + key * 4 + UInt8(offset), peer, score))
            }
            films.append(Club.film(30 + key, "Gleicher Titel", date, rows))
        }
        let source = try Club.source(films, members: members)
        let reverse = try Club.source(Array(films.reversed()), members: Array(members.reversed()))
        let report = try #require(Calculator.calculate(
            index: source.index(calendar: Club.calendar), year: 2026, memberID: Club.a.id))
        let other = try #require(Calculator.calculate(
            index: reverse.index(calendar: Club.calendar), year: 2026, memberID: Club.a.id))
        #expect(report == other)
        #expect(report.busiestMonths.count == 5)
        #expect(report.busiestMonths.examples.map(\.id) == [1, 3, 6])
        let first = [Club.id(30), Club.id(31), Club.id(32)]
        #expect(report.bestRated.count == 5)
        #expect(report.bestRated.examples.map(\.filmID) == first)
        #expect(report.largestGap.count == 5)
        #expect(report.largestGap.examples.map(\.filmID) == first)
        #expect(report.largestGap.examples.map(\.difference) == [1, -1, 1])
        #expect(report.largestGap.examples.map(\.otherCount) == [4, 4, 4])
        #expect(report.mostSimilar.count == 4)
        #expect(report.mostSimilar.examples.map(\.memberID) == [Club.b.id, Club.c.id, d.id])
        #expect(report.mostSimilar.examples.map(\.sharedFilmCount) == [5, 5, 5])
        #expect(report.mostSimilar.examples.map(\.averageDifference) == [1, 1, 1])
        #expect(report.filmIDs == Set(first))
        #expect(report.peerIDs == [Club.b.id, Club.c.id, d.id])
        let forward = try await YearInReviewPersonalSceneFixture(films, members: members)
        let reversed = try await YearInReviewPersonalSceneFixture(Array(films.reversed()), members: Array(members.reversed()))
        #expect(forward.scenes == reversed.scenes)
        #expect(forward.scenes.gapCount == 5 && forward.scenes.awardCount == 5 && forward.scenes.twinCount == 4)
        #expect(forward.scenes.gaps.map(\.gap) == report.largestGap.examples)
        #expect(forward.scenes.awards.map(\.score) == report.bestRated.examples)
        #expect(forward.scenes.twins.map(\.peer) == report.mostSimilar.examples)
    }

    @Test func zeroDistanceIsAValidClosestPeerButNeverAFilmGap() throws {
        var films: [Movie] = []
        for position in 0..<3 {
            let key = UInt8(position)
            let rows = [Club.row(80 + key, Club.a, 7), Club.row(90 + key, Club.b, 7),
                        Club.row(100 + key, Club.c, 6)]
            films.append(Club.film(30 + key, "Abstand", Club.now, rows))
        }
        let index = try Club.source(films).index(calendar: Club.calendar)
        let result = try #require(Calculator.calculate(index: index, year: 2026, memberID: Club.a.id))
        #expect(result.eligiblePeerCount == 2)
        #expect(result.mostSimilar.count == 1)
        #expect(result.mostSimilar.examples == [
            YearInReviewPersonalPeer(memberID: Club.b.id, sharedFilmCount: 3, averageDifference: 0)
        ])
        let pairIndex = try Club.source(films, members: [Club.b, Club.a]).index(calendar: Club.calendar)
        let pair = try #require(Calculator.calculate(index: pairIndex, year: 2026, memberID: Club.a.id))
        #expect(pair.comparableFilmCount == 3)
        #expect(pair.largestGap.count == 0)
        #expect(pair.mostSimilar == result.mostSimilar)
    }

    @Test func nearTiesStayRelativeToTheTruePeakInEitherOrder() {
        let values = [8.0, 8.0 + 0.75e-9, 8.0 + 1.5e-9]
        let ids = [Club.id(30), Club.id(31), Club.id(32)]
        for order in [[0, 1, 2], [2, 1, 0]] {
            var peak = YearInReviewPersonalPeak<UUID>()
            for position in order {
                peak.record(ids[position], id: ids[position], value: values[position])
            }
            let leaders = peak.leaders()
            #expect(leaders.count == 2)
            #expect(leaders.examples == [Club.id(31), Club.id(32)])
        }
    }
}
