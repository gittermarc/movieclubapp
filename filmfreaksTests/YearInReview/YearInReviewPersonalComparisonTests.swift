import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewPersonalComparisonTests {
    private typealias Club = YearInReviewHistory
    private typealias Peer = YearInReviewPersonalPeer

    private func report(_ films: [Movie], members: [User] = Club.members) throws -> YearInReviewPersonalReport {
        let index = try Club.source(films, members: members).index(calendar: Club.calendar)
        return try #require(YearInReviewPersonalCalculator.calculate(index: index, year: 2026, memberID: Club.a.id))
    }

    @Test func eachOtherIndividualNumberCountsOnceIncludingCriteria() async throws {
        let d = User(id: Club.id(6), name: "D")
        let movie = Club.film(30, "Gemischt", Club.now, [
            Club.row(80, Club.a, 9), Club.row(81, Club.b, 7),
            Club.row(82, Club.c, nil, criteria: [.music: 1, .action: 2]),
            Club.row(83, d, nil, comment: "Text")
        ])
        let result = try report([movie], members: Club.members + [d])
        // Other individual scores are 7 and 5. The group score based on Fazit alone would be 8.
        let gap = try #require(result.largestGap.examples.first)
        #expect(gap.value == 9)
        #expect(gap.otherCount == 2)
        #expect(gap.otherAverage == 6)
        #expect(gap.difference == 3)
        #expect(result.eligiblePeerCount == 0)
        let more = Club.film(31, "Solo", Club.now, [Club.row(85, Club.a, 7)])
        let projection = try await YearInReviewPersonalSceneFixture([movie, more], members: Club.members + [d])
        #expect(projection.scenes.gaps.first?.gap == gap)
        #expect(projection.scenes.gaps.first?.source == .fazit)
        #expect(projection.scenes.twins.isEmpty)
    }

    @Test func aTinySignedDifferenceSurvivesIdenticalRoundedDigits() {
        let high = YearInReviewPersonalGap(filmID: Club.id(1), value: 7, otherAverage: 6.9998, otherCount: 1)
        let low = YearInReviewPersonalGap(filmID: Club.id(2), value: 7, otherAverage: 7.0002, otherCount: 2)
        #expect(YearInReviewPersonalText.gap(high) == "Weniger als 0,001 Punkte höher")
        #expect(YearInReviewPersonalText.gap(low) == "Weniger als 0,001 Punkte niedriger")
    }

    @Test func agreementWithTheOtherMeanIsNotDisagreement() throws {
        let movie = Club.film(30, "Mitte", Club.now, [
            Club.row(80, Club.a, 7), Club.row(81, Club.b, 5), Club.row(82, Club.c, 9)
        ])
        let result = try report([movie])
        #expect(result.comparableFilmCount == 1)
        #expect(result.largestGap.count == 0)
        #expect(result.largestGap.examples.isEmpty)
        #expect(result.eligiblePeerCount == 0)
    }

    @Test func criteriaThirdsDoNotLoseAnExactBoundaryToBinaryRounding() throws {
        // Distances of 7/3, 1/3, 1/3, 2 and 2 total exactly seven points.
        let films = [
            Club.film(30, "Eins", Club.now, [Club.row(80, Club.a, 1),
                Club.row(90, Club.b, nil, criteria: [.music: 1])]),
            Club.film(31, "Zwei", Club.now, [Club.row(81, Club.a, 7),
                Club.row(91, Club.b, nil, criteria: [.music: 2])]),
            Club.film(32, "Drei", Club.now, [Club.row(82, Club.a, 7),
                Club.row(92, Club.b, nil, criteria: [.music: 2])]),
            Club.film(33, "Vier", Club.now, [Club.row(83, Club.a, 7), Club.row(93, Club.b, 5)]),
            Club.film(34, "Fünf", Club.now, [Club.row(84, Club.a, 7), Club.row(94, Club.b, 5)])
        ]
        let result = try report(films)
        #expect(result.mostSimilar.examples == [Peer(memberID: Club.b.id, sharedFilmCount: 5, averageDifference: 1.4)])
    }

    @Test func absoluteDifferencesIncludeTheThresholdAndRejectALargerMean() throws {
        func films(last: Int) -> [Movie] {
            [6, 4, 6, 3, last].enumerated().map { position, score in
                let key = UInt8(position)
                return Club.film(30 + key, "Abstand", Club.now, [
                    Club.row(80 + key, Club.a, 5), Club.row(90 + key, Club.b, score)
                ])
            }
        }
        // Opposite signs must never cancel. The distances sum to 7, then 8.
        let exact = try report(films(last: 7))
        #expect(exact.eligiblePeerCount == 1)
        #expect(exact.mostSimilar.examples == [Peer(memberID: Club.b.id, sharedFilmCount: 5, averageDifference: 1.4)])
        let above = try report(films(last: 8))
        #expect(above.eligiblePeerCount == 1)
        #expect(above.mostSimilar.count == 0)
        #expect(above.mostSimilar.examples.isEmpty)
    }

    @Test func aReplacedScoreCannotQualifyAsAThirdSharedFilm() throws {
        let films = [
            Club.film(30, "Eins", Club.now, [
                Club.row(80, Club.a, 7), Club.row(81, Club.b, 7), Club.row(82, Club.b, 7)
            ]),
            Club.film(31, "Zwei", Club.now, [Club.row(83, Club.a, 9), Club.row(84, Club.b, 9)]),
            Club.film(32, "Drei", Club.now, [
                Club.row(85, Club.a, 8), Club.row(86, Club.b, 8),
                Club.row(87, Club.b, nil, comment: "Text", updated: Club.now)
            ])
        ]
        let result = try report(films)
        #expect(result.numericCount == 3)
        #expect(result.comparableFilmCount == 2)
        #expect(result.largestGap.count == 0)
        #expect(result.eligiblePeerCount == 0)
        #expect(result.mostSimilar.count == 0)
    }

    @Test func betterPairWithoutTheSelectedMemberCannotReplaceTwoTiedNamesakes() throws {
        let b = User(id: Club.b.id, name: "Alex")
        let c = User(id: Club.c.id, name: "Alex")
        // B and C match exactly. A differs by 1 from each, with different sample sizes.
        var movies: [Movie] = []
        for position in 0..<4 {
            let key = UInt8(position)
            var rows = [Club.row(80 + key, Club.a, 6), Club.row(90 + key, b, 7)]
            if position < 3 { rows.append(Club.row(100 + key, c, 7)) }
            movies.append(Club.film(30 + key, "Gleichstand", Club.now, rows))
        }
        let result = try report(movies, members: [c, Club.a, b])
        #expect(result.eligiblePeerCount == 2)
        #expect(result.mostSimilar.count == 2)
        #expect(result.mostSimilar.examples == [
            Peer(memberID: b.id, sharedFilmCount: 4, averageDifference: 1),
            Peer(memberID: c.id, sharedFilmCount: 3, averageDifference: 1)
        ])
        #expect(result.peerIDs == [b.id, c.id])
    }
}
