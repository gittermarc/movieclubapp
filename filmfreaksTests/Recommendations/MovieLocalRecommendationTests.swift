import Foundation
import Testing
@testable import filmfreaks

struct MovieLocalRecommendationTests {
    private typealias Club = MovieTasteClubFixture

    @Test func unknownNeutralAndNegativeStayDistinctAcrossLocalUUIDs() throws {
        let taste = try MovieRecommendationFixture.taste(.member(Club.frequent.id))
        let negative = Movie(id: Club.id(71), title: "Drama", year: "2020", tmdbId: 99, genreIds: [18])
        let positive = Movie(id: Club.id(72), title: "Action", year: "2020", tmdbId: 99, genreIds: [28])
        let unknown = Movie(id: Club.id(73), title: "Offen", year: "2020", tmdbRating: 10)
        let neutral = Movie(id: Club.id(74), title: "Beides", year: "2020", genreIds: [28, 18, 28])
        let candidates = [negative, unknown, neutral, positive, positive].map(MovieLocalCandidate.init)
        let rows = MovieRecommendationRanker(taste: taste, mode: .standard).local(candidates)
        #expect(rows.map(\.id) == [positive.id, unknown.id, neutral.id, negative.id])
        let up = try #require(rows.first?.score)
        let down = try #require(rows.last?.score)
        #expect(abs(up - 1.0 / 18.0) < 1e-12)
        #expect(abs(down + 1.0 / 18.0) < 1e-12)
        let missing = try #require(rows.first { $0.id == unknown.id })
        let measured = try #require(rows.first { $0.id == neutral.id })
        #expect(missing.score == nil)
        #expect(missing.reasons.isEmpty)
        #expect(measured.score == 0)
        let proof = try #require(measured.reasons.first)
        guard case .features(let match) = proof else {
            Issue.record("Expected evidence for measured neutrality")
            return
        }
        #expect(match.facts.map(\.feature) == [.genre(18), .genre(28)])
        #expect(match.signal.support == 1)
        #expect(!match.signal.hasConflict)
    }

    @Test func samePersonHasOppositeEvidenceInTwoRolesWithoutTMDbIDs() throws {
        let person = CastMember(personId: 41, name: "Ada")
        var good = Club.film(31, [Club.row(81, Club.strict, 9)])
        var bad = Club.film(32, [Club.row(82, Club.strict, 3)])
        good.directors = [person]
        bad.cast = [person]
        let input = try Club.input([good, bad])
        let taste = MovieTasteCalculator.calculate(input, for: .club)
        let directed = Movie(id: Club.id(33), title: "D", year: "2025", directors: [person])
        let acted = Movie(id: Club.id(34), title: "A", year: "2025", cast: [person, person])
        let rows = MovieRecommendationRanker(taste: taste, mode: .standard)
            .local([MovieLocalCandidate(acted), MovieLocalCandidate(directed)])
        #expect(rows.map(\.id) == [directed.id, acted.id])
        for row in rows {
            let reason = try #require(row.reasons.first)
            guard case .features(let match) = reason else {
                Issue.record("Expected role evidence")
                return
            }
            let feature: MovieTasteFeature = row.id == directed.id ? .director(41) : .cast(41)
            #expect(match.facts.map(\.feature) == [feature])
            let sign = row.id == directed.id ? 1.0 : -1.0
            #expect(abs(match.points - sign / 24.0) < 1e-12)
        }
    }

    @Test func allLocalCandidatesRemainAndCorrelatedKeywordsCountOncePerRole() throws {
        let taste = try MovieRecommendationFixture.taste(.member(Club.frequent.id))
        let movies = (90..<110).map { number in
            Movie(id: Club.id(UInt8(number)), title: "Lokal \(number)", year: "2025",
                  genres: ["Action"], keywordIds: [700, 701, 700])
        }
        let candidates = movies.map(MovieLocalCandidate.init)
        let standard = MovieRecommendationRanker(taste: taste, mode: .standard).local(candidates)
        let explore = MovieRecommendationRanker(taste: taste, mode: .explore).local(candidates)
        #expect(standard.count == 20)
        #expect(standard.map(\.id) == movies.map(\.id))
        #expect(standard == explore)
        for row in standard {
            let points = try #require(row.score)
            #expect(abs(points - 7.0 / 144.0) < 1e-12)
        }
    }
}
