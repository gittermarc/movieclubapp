#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportFieldTests {
    private typealias Fixture = CollectionExportFieldFixture
    private typealias Club = YearInReviewHistory

    @Test func completeDocumentMatchesHandWrittenValuesAndOriginalTextBytes() async throws {
        let actual = try await Fixture.document(
            watched: [Fixture.watched], backlog: [Fixture.backlog], options: Fixture.full
        )
        let scores = CollectionExportScores(
            action: 0, suspense: 1, emotion: 2, humor: 3, music: -2, ambition: 8, erotic: 4
        )
        let row = CollectionExportRating(
            ratingKey: "R000001", profileKey: "P000001", reviewerName: "  Rene\u{301}  ",
            updatedAt: "2026-01-02T03:04:05.875Z", fazitScore: 15, scores: scores,
            comment: "  „Cafe\u{301}“ ☕️\r\n\n\tZweite Zeile 🎞️  "
        )
        let watched = CollectionExportFilm(
            filmKey: "F000001", list: .watched, title: "Licht, Ton", year: " 1998/99 ", tmdbId: 27,
            watchedDate: "2025-12-31T23:15:00.375Z", watchedDay: "2026-01-01",
            watchedLocation: "  Saal 2  ", addedAt: "2024-02-29T15:00:00.625Z",
            genres: ["Thriller", "Drama", "Thriller"], directors: ["Yun", "Ari"], cast: ["Zoe", "Ana"],
            ratings: [row]
        )
        let backlog = CollectionExportFilm(
            filmKey: "F000002", list: .backlog, title: "Vormerkung", year: "", tmdbId: nil,
            watchedDate: "2026-07-14T22:30:00.000Z", watchedDay: "2026-07-15",
            watchedLocation: nil, addedAt: nil, genres: [], directors: nil, cast: [], ratings: []
        )
        let selection = CollectionExportSelection(
            movies: .both, ratings: .all, backlogRatings: true,
            reviewerNames: true, comments: true, locations: true
        )
        let expected = CollectionExportDocument(
            schemaVersion: 1, exportedAt: "2026-09-30T12:00:00.125Z", timeZone: "Europe/Berlin",
            selection: selection, films: [watched, backlog]
        )
        #expect(actual == expected)
        // String equality alone treats NFC and NFD as equivalent.
        let saved = try #require(actual.films.first?.ratings.first)
        let name = try #require(saved.reviewerName)
        let comment = try #require(saved.comment)
        #expect(Data(name.utf8) == Data("  Rene\u{301}  ".utf8))
        #expect(Data(comment.utf8) == Data("  „Cafe\u{301}“ ☕️\r\n\n\tZweite Zeile 🎞️  ".utf8))
    }

    @Test func onlyVersionOneFieldsReachTheDocumentEvenWithEveryGrant() async throws {
        let document = try await Fixture.document(
            watched: [Fixture.watched], backlog: [Fixture.backlog], options: Fixture.full
        )
        let film = try #require(document.films.first)
        let row = try #require(film.ratings.first)
        checkFields(document, ["schemaVersion", "exportedAt", "timeZone", "selection", "films"])
        checkFields(document.selection, ["movies", "ratings", "backlogRatings", "reviewerNames", "comments", "locations"])
        checkFields(film, ["filmKey", "list", "title", "year", "tmdbId", "watchedDate", "watchedDay",
                           "watchedLocation", "addedAt", "genres", "directors", "cast", "ratings"])
        checkFields(row, ["ratingKey", "profileKey", "reviewerName", "updatedAt", "fazitScore", "scores", "comment"])
        checkFields(row.scores, ["action", "suspense", "emotion", "humor", "music", "ambition", "erotic"])
    }

    private func checkFields(_ value: Any, _ allowed: [String]) {
        let actual = Mirror(reflecting: value).children.map { $0.label ?? "" }.sorted()
        let expected = allowed.sorted()
        #expect(actual == expected)
    }

    @Test func changingUnapprovedFieldsLeavesTheEntireDocumentUnchanged() async throws {
        let options = CollectionExportOptions(movies: .watched, ratings: .all)
        let original = try await Fixture.document(watched: [Fixture.watched], options: options)
        var changed = Fixture.watched
        changed.watchedLocation = "PRIVATE-WATCHED-LOCATION"
        changed.ratings[0].reviewerName = "PRIVATE-REVIEWER-NAME"
        changed.ratings[0].comment = "PRIVATE-COMMENT"
        let document = try await Fixture.document(watched: [changed], options: options)
        #expect(document == original)
        let film = try #require(document.films.first)
        let row = try #require(film.ratings.first)
        #expect(film.watchedLocation == nil)
        #expect(row.reviewerName == nil)
        #expect(row.comment == nil)
        #expect(row.profileKey == "P000001")
    }

    @Test func emptyValuesSurviveAndAbsentValuesStayAbsent() async throws {
        let empty = Rating(id: Club.id(81), reviewerName: "", scores: [.music: 0], comment: "")
        let missing = Rating(id: Club.id(82), reviewerName: "", scores: [:], updatedAt: Club.now)
        let film = Movie(
            id: Club.id(83), title: "", year: "", tmdbRating: 7.8, ratings: [empty, missing],
            watchedLocation: "", tmdbId: 0, cast: [], directors: [], addedAt: Club.now
        )
        let actual = try await Fixture.document(watched: [film], options: Fixture.full)
        let projected = try #require(actual.films.first)
        #expect(projected.title == "")
        #expect(projected.year == "")
        #expect(projected.tmdbId == nil)
        #expect(projected.watchedDate == nil)
        #expect(projected.watchedDay == nil)
        #expect(projected.watchedLocation == "")
        #expect(projected.addedAt == "2026-09-30T12:00:00.000Z")
        #expect(projected.genres == nil)
        #expect(projected.cast?.isEmpty == true)
        #expect(projected.directors?.isEmpty == true)
        try #require(projected.ratings.count == 2)
        let first = projected.ratings[0]
        let last = projected.ratings[1]
        #expect(first.profileKey == nil)
        #expect(first.reviewerName == "")
        #expect(first.comment == "")
        #expect(first.updatedAt == nil)
        #expect(first.fazitScore == nil)
        #expect(first.scores.music == 0)
        #expect(last.comment == nil)
        #expect(last.fazitScore == nil)
        #expect(last.scores.music == nil)
        #expect(last.updatedAt == "2026-09-30T12:00:00.000Z")
    }

    @Test func frozenZoneDeterminesTheDayAtWinterAndSummerOffsets() async throws {
        let films = [
            Movie(id: Club.id(91), title: "Winter", year: "2026", watchedDate: Club.instant("2026-01-01T04:30:00Z")),
            Movie(id: Club.id(92), title: "Sommer", year: "2026", watchedDate: Club.instant("2026-07-14T04:30:00Z"))
        ]
        let actual = try await Fixture.document(
            watched: films, options: CollectionExportOptions(), zoneID: "America/New_York"
        )
        #expect(actual.timeZone == "America/New_York")
        #expect(actual.films.compactMap(\.watchedDay) == ["2025-12-31", "2026-07-14"])
        let utc = actual.films.compactMap(\.watchedDate)
        #expect(utc == ["2026-01-01T04:30:00.000Z", "2026-07-14T04:30:00.000Z"])
    }

    @Test func millisecondPrecisionRetainsTheOriginalDayAtMidnight() throws {
        let clock = CollectionExportTime(
            exportedAt: Club.now, calendar: Calendar(identifier: .buddhist),
            timeZone: .gmt, locale: Locale(identifier: "ar_EG")
        )
        let last = Club.instant("2026-01-01T00:00:00Z").addingTimeInterval(-0.0002)
        let instant = try clock.instant(last)
        let day = try clock.day(last)
        let prior = try clock.instant(Date(timeIntervalSince1970: -0.125))
        #expect(instant == "2025-12-31T23:59:59.999Z")
        #expect(day == "2025-12-31")
        #expect(prior == "1969-12-31T23:59:59.875Z")
    }
}
#endif
