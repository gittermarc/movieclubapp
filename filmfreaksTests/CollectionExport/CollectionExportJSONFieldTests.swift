#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportJSONFieldTests {
    private typealias Fixture = CollectionExportFieldFixture
    private typealias Club = YearInReviewHistory

    @Test(arguments: [CollectionExportMovies.both, .watched, .backlog],
          [CollectionExportRatings.none, .mine, .all])
    func everyGrantReachesOnlyItsPermittedRowsAndFields(
        movies: CollectionExportMovies, ratings: CollectionExportRatings
    ) async throws {
        let rig = try CollectionExportTestStores(groupID: Fixture.group)
        defer { try? rig.resources.dispose() }
        await rig.groups.refresh()
        var backlog = Fixture.backlog
        backlog.ratings = [
            Club.row(95, Fixture.member, 4, name: "Früher", comment: "Eigen"),
            Club.row(96, Club.b, nil, name: "Gast", comment: "Fremd")
        ]
        let members = [Fixture.member, Club.b]
        rig.publish(watched: [Fixture.watched], backlog: [backlog], members: members)
        rig.users.selectedUser = Fixture.member
        let source = try rig.capture().get()
        let inventory = try await source.validated()
        let zone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let time = CollectionExportTime(
            exportedAt: Club.now, calendar: Calendar(identifier: .gregorian),
            timeZone: zone, locale: Locale(identifier: "de_DE")
        )
        for decision in CollectionExportBacklogDecision.allCases {
            for mask in 0..<8 {
                let expected = CollectionExportJSONFieldMatrix.expected(movies, ratings, decision, mask)
                let options = CollectionExportOptions(
                    movies: movies, ratings: ratings, backlogDecision: decision,
                    reviewerNames: mask & 1 != 0, comments: mask & 2 != 0, locations: mask & 4 != 0
                )
                do {
                    let result = try await CollectionExportProjector.project(inventory, options: options, time: time)
                    let permitted = try #require(expected)
                    let file = try await CollectionExportJSON.encode(result.document)
                    let actual = try CollectionExportJSONReader.read(file.data)
                    #expect(actual == permitted, "Decision \(decision), field mask \(mask)")
                } catch CollectionExportProjectionError.backlogDecisionRequired {
                    #expect(expected == nil)
                }
            }
        }
        #expect(rig.current(source))
        #expect(rig.movies.movies == [Fixture.watched])
        #expect(rig.movies.backlogMovies == [backlog])
        #expect(rig.users.users == members)
        #expect(rig.users.selectedUser == Fixture.member)
        #expect(rig.movies.pendingRatingChangesCount == 0)
    }

    @Test func decodedTextRetainsExactUTF8IncludingFormulasAndEveryC0Control() async throws {
        let controls = String(decoding: Array(UInt8(0)..<UInt8(32)), as: UTF8.self)
        let title = "=1+2 \"ÄÖÜ\" \\ / \u{2028} 🎬"
        let name = "+Zoë Zoe\u{308}"
        let place = "-Saal 1\t\n"
        let comment = "@SUM(A1:A2)\r\n\(controls)\u{2029} 👨‍👩‍👧‍👦 e\u{301}  "
        var movie = Fixture.watched
        movie.title = title
        movie.watchedLocation = place
        movie.ratings[0].reviewerName = name
        movie.ratings[0].comment = comment
        movie.genres = [comment, name, title, place]
        let decoded = try await roundTrip([movie])
        let film = try #require(decoded.films.first)
        let row = try #require(film.ratings.first)
        let actual: [String?] = [film.title, row.reviewerName, film.watchedLocation, row.comment]
        let fields = actual.compactMap { $0 }.map { Data($0.utf8) }
        let genres = try #require(film.genres)
        #expect(fields == [title, name, place, comment].map { Data($0.utf8) })
        #expect(genres.map { Data($0.utf8) } == [comment, name, title, place].map { Data($0.utf8) })
    }

    @Test func emptyRowMissingCriteriaZeroAndEmptyListsRemainDistinct() async throws {
        let empty = Rating(id: Club.id(81), reviewerName: "", scores: [:])
        let zero = Rating(id: Club.id(82), reviewerName: "", scores: [.emotion: 0], comment: "", updatedAt: Club.now)
        let movie = Movie(
            id: Club.id(83), title: "", year: " 19??/2000 ", tmdbRating: 9.9, ratings: [empty, zero],
            watchedLocation: "", tmdbId: 0, genres: [], directors: [], addedAt: Club.now
        )
        let decoded = try await roundTrip([movie])
        let film = try #require(decoded.films.first)
        #expect(film.title == "")
        #expect(film.year == " 19??/2000 ")
        #expect(film.tmdbId == nil)
        #expect(film.watchedDate == nil)
        #expect(film.watchedDay == nil)
        #expect(film.watchedLocation == "")
        #expect(film.addedAt == "2026-09-30T12:00:00.000Z")
        #expect(film.genres?.isEmpty == true)
        #expect(film.directors?.isEmpty == true)
        #expect(film.cast == nil)
        try #require(film.ratings.count == 2)
        let first = film.ratings[0]
        let second = film.ratings[1]
        #expect(first.profileKey == nil)
        #expect(first.reviewerName == "")
        #expect(first.updatedAt == nil)
        #expect(first.fazitScore == nil)
        #expect(first.comment == nil)
        #expect(first.scores.emotion == nil)
        #expect(second.comment == "")
        #expect(second.updatedAt == "2026-09-30T12:00:00.000Z")
        #expect(second.scores.emotion == 0)
        #expect(second.scores.music == nil)
    }

    @Test func localDayChangesAcrossTheSpringClockChangeButUTCDoesNot() async throws {
        let films = [
            Club.film(91, "Vorher", Club.instant("2026-03-08T04:30:00Z")),
            Club.film(92, "Nachher", Club.instant("2026-03-09T04:30:00Z"))
        ].map { original in
            var movie = original
            movie.groupId = Fixture.group
            return movie
        }
        let ny = try await roundTrip(films, zone: "America/New_York")
        let berlin = try await roundTrip(films, zone: "Europe/Berlin")
        #expect(ny.timeZone == "America/New_York")
        #expect(berlin.timeZone == "Europe/Berlin")
        #expect(ny.films.compactMap(\.watchedDay) == ["2026-03-07", "2026-03-09"])
        #expect(berlin.films.compactMap(\.watchedDay) == ["2026-03-08", "2026-03-09"])
        let utc = ["2026-03-08T04:30:00.000Z", "2026-03-09T04:30:00.000Z"]
        #expect(ny.films.compactMap(\.watchedDate) == utc)
        #expect(berlin.films.compactMap(\.watchedDate) == utc)
    }

    private func roundTrip(_ movies: [Movie], zone: String = "Europe/Berlin") async throws -> CollectionExportDocument {
        let input = try await Fixture.document(watched: movies, options: Fixture.full, zoneID: zone)
        let file = try await CollectionExportJSON.encode(input)
        return try CollectionExportJSONReader.read(file.data)
    }
}
#endif
