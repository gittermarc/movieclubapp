import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewImageCatalogTests {
    private typealias Club = YearInReviewHistory

    @Test func onlyDatedUniqueWatchedIDsSurviveEvenWithIdenticalTitlesAndExternalIDs() async throws {
        var first = Club.film(31, "Film", Club.now)
        first.posterPath = "/first.jpg"
        first.tmdbId = 32
        var second = first
        second.id = Club.id(32)
        second.posterPath = " second.jpg "
        var foreign = Club.film(33, "Fremd", Club.now)
        foreign.groupId = "outside"
        let duplicate = Club.film(34, "Doppelt", Club.now)
        let overlap = Club.film(35, "Überschneidung", Club.now)
        let backlog = Club.film(36, "Backlog", Club.now)
        let undated = Club.film(37, "Unbekannt", nil)
        let future = Club.film(38, "Morgen", Club.instant("2026-10-01T00:00:00Z"))
        let unrequested = Club.film(39, "Nicht angefordert", Club.now)
        let excluded = [foreign, duplicate, overlap, undated, future, duplicate, unrequested]
        let movies = [first, second] + excluded.map { movie in
            var copy = movie
            copy.tmdbId = 32
            copy.posterPath = "/must-not-appear.jpg"
            return copy
        }
        var requested = Set(movies.map(\.id))
        requested.remove(unrequested.id)
        requested.insert(backlog.id)
        for list in [movies, Array(movies.reversed())] {
            let source = try Club.source(list, backlog: [backlog, overlap])
            let index = source.index(calendar: Club.calendar)
            let catalog = try #require(source.imageCatalog(for: index))
            let result = try await catalog.evidence(for: requested, year: 2026, perspective: .club)
            #expect(Set(result.keys) == [first.id, second.id])
            #expect(result[first.id]?.posterPath == "/first.jpg")
            #expect(result[second.id]?.posterPath == "/second.jpg")
            #expect(result[first.id]?.tmdbID == 32)
            #expect(result[second.id]?.tmdbID == 32)
        }
    }

    @Test func aTextContributionAuthorizesOnlyItsOwnProfileAndMonth() async throws {
        var movies = Club.watched
        let mist = Club.id(14)
        let position = try #require(movies.firstIndex { $0.id == mist })
        movies[position].posterPath = "/mist.jpg"
        let source = try Club.source(movies)
        let index = source.index(calendar: Club.calendar)
        let catalog = try #require(source.imageCatalog(for: index))
        let report = try #require(YearInReviewPersonalCalculator.calculate(
            index: index, year: 2026, memberID: Club.a.id
        ))
        #expect(!report.filmIDs.contains(mist))
        let ids = Set(movies.map(\.id))
        let march = try await catalog.evidence(for: ids, year: 2026, perspective: .personal,
                                               memberID: Club.a.id, month: 3)
        #expect(Set(march.keys) == [Club.id(12), Club.id(13), mist])
        #expect(march[mist]?.posterPath == "/mist.jpg")
        for member in [nil, Club.b.id, Club.c.id, Club.id(99)] {
            let refused = try await catalog.evidence(for: [mist], year: 2026, perspective: .personal,
                                                     memberID: member)
            #expect(refused.isEmpty)
        }
        let january = try await catalog.evidence(for: [mist], year: 2026, perspective: .personal,
                                                 memberID: Club.a.id, month: 1)
        #expect(january.isEmpty)
        let empty = try await catalog.evidence(for: ids, year: 2025, perspective: .personal,
                                               memberID: Club.c.id)
        #expect(empty.isEmpty)
        let outside = try await catalog.evidence(for: ids, year: 2026, perspective: .club, month: 13)
        #expect(outside.isEmpty)
    }

    @Test func pathsAndPositiveIDsAreIndependentAndOnlyIndexedCastCanBeUsed() async throws {
        var movies = Club.watched
        movies[0].posterPath = "https://example.invalid/first.jpg"
        movies[0].tmdbId = 0
        movies[0].cast = [CastMember(personId: 5, name: "Liv"), CastMember(personId: 6, name: "Unknown")]
        movies[0].directors = [CastMember(personId: 8, name: "Ada")]
        movies[1].posterPath = "/../second.jpg"
        movies[1].tmdbId = 7
        movies[2].posterPath = "/third.jpg"
        movies[2].tmdbId = -1
        let source = try Club.source(movies)
        let index = source.index(calendar: Club.calendar)
        let baseline = try Club.source().index(calendar: Club.calendar)
        #expect(index.films[Club.id(12)] == baseline.films[Club.id(12)])
        let catalog = try #require(source.imageCatalog(for: index))
        let ids = Set(movies.prefix(3).map(\.id))
        let result = try await catalog.evidence(for: ids, year: 2026, perspective: .club)
        #expect(Set(result.keys) == ids)
        #expect(result[Club.id(11)]?.castIDs.isEmpty == true)
        let portraits = try await catalog.evidence(for: ids, year: 2026, perspective: .club, personID: 5)
        #expect(Set(portraits.keys) == [Club.id(11)])
        #expect(portraits[Club.id(11)]?.castIDs == [5])
        for excludedID in [0, 6, 8] {
            let excluded = try await catalog.evidence(for: ids, year: 2026, perspective: .club, personID: excludedID)
            #expect(excluded.isEmpty)
        }
        #expect(result[Club.id(11)]?.posterPath == nil)
        #expect(result[Club.id(11)]?.tmdbID == nil)
        #expect(result[Club.id(12)]?.posterPath == nil)
        #expect(result[Club.id(12)]?.tmdbID == 7)
        #expect(result[Club.id(13)]?.posterPath == "/third.jpg")
        #expect(result[Club.id(13)]?.tmdbID == nil)
    }
}
