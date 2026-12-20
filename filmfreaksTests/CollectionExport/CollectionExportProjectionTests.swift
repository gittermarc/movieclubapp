#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportProjectionTests {
    private typealias Fixture = CollectionExportProjectionFixture
    private typealias Club = YearInReviewHistory

    @Test func watchedHistoryMatchesAllNineteenPositionsAndTheirOriginalOrder() async throws {
        let inventory = try await Fixture.inventory(selected: Club.c, members: Club.members, backlog: [])
        let options = CollectionExportOptions(movies: .watched, ratings: .all, reviewerNames: true, comments: true)
        let result = try await CollectionExportProjector.project(inventory, options: options, time: Fixture.time())
        let films = result.document.films
        let rows = films.flatMap(\.ratings)
        #expect(result.document.exportedAt == "2026-09-30T12:00:00.000Z")
        #expect(films.map(\.title) == ["Brücke", "Hafen", "Flut", "Nebel", "Licht", "Ohne Datum",
                                     "Deich", "Sand", "Strand", "Eis"])
        #expect(films.map { $0.ratings.count } == [3, 3, 3, 2, 0, 1, 2, 2, 2, 1])
        #expect(result.review.filmsWithRatings == 9)
        #expect(rows.count == 19)
        let expectedNames = ["A", "B", "C", "A", "B", "C", "A", "B", "C", "A", "A", "B", "A", "B", "A", "B", "A", "B", "A"]
        #expect(rows.compactMap(\.reviewerName) == expectedNames)
        #expect(rows.filter { $0.profileKey == "P000001" }.count == 9)
        #expect(rows.filter { $0.profileKey == "P000002" }.count == 7)
        #expect(rows.filter { $0.profileKey == "P000003" }.count == 3)
        let verdicts: [Int?] = [8, nil, nil, 6, 8, 10, 9, 9, 9, 9, nil, 4, 6, 8, 7, 7, 8, 6, 5]
        #expect(rows.map(\.fazitScore) == verdicts)
        #expect(rows.compactMap(\.fazitScore).count == 16)
        #expect(rows.compactMap(\.comment) == ["Nur Text", "Noch einmal sehen"])
        let dated = films.filter { $0.watchedDay?.hasPrefix("2026-") == true }
        #expect(dated.count == 5)
        #expect(dated.flatMap(\.ratings).count == 11)
        try #require(films.count == 10)
        try #require(films[0].ratings.count == 3)
        #expect(films[0].ratings[0].fazitScore == 8)
        #expect(films[0].ratings[1].scores.action == 3)
        #expect(films[0].ratings[1].scores.music == 3)
        #expect(films[0].ratings[2].comment == "Nur Text")
        #expect(films[3].ratings.first?.fazitScore == 9)
        #expect(films[3].ratings.last?.comment == "Noch einmal sehen")
        #expect(films[4].ratings.isEmpty)
        #expect(films[5].watchedDate == nil)
        #expect(films[5].watchedDay == nil)
        #expect(films[5].ratings.first?.fazitScore == 4)
        #expect(films[9].watchedDay == "2025-12-31")
        #expect(films[9].ratings.first?.updatedAt == "2026-01-02T12:00:00.000Z")
    }

    @Test func theLastBacklogRowStaysUnassignedAndKeysStartOverForEachRequest() async throws {
        let inventory = try await Fixture.inventory(selected: nil)
        let time = try Fixture.time()
        let options = CollectionExportOptions(ratings: .all, backlogDecision: .include, reviewerNames: true, comments: true)
        let full = try await CollectionExportProjector.project(inventory, options: options, time: time)
        let repeated = try await CollectionExportProjector.project(inventory, options: options, time: time)
        #expect(full == repeated)
        let after = try #require(full.document.films.last)
        #expect(after.title == "Nachspiel")
        #expect(after.list == .backlog)
        #expect(after.filmKey == "F000012")
        #expect(after.year == "1998")
        #expect(after.watchedDate == nil)
        let row = try #require(after.ratings.first)
        #expect(row.ratingKey == "R000020")
        #expect(row.profileKey == nil)
        #expect(row.reviewerName == "Ehemalig")
        #expect(row.fazitScore == 7)
        #expect(row.comment == "Früher gesehen")
        let only = CollectionExportOptions(movies: .backlog, ratings: .all, backlogDecision: .include)
        let backlog = try await CollectionExportProjector.project(inventory, options: only, time: time)
        #expect(backlog.document.films.map(\.filmKey) == ["F000001", "F000002"])
        #expect(backlog.document.films.first?.title == "Matinee")
        #expect(backlog.document.films.first?.ratings.isEmpty == true)
        #expect(backlog.document.films.last?.ratings.first?.ratingKey == "R000001")
        #expect(CollectionExportKeys.film(number: 1_000_000) == "F1000000")
    }

    @Test func independentFieldGrantsReachOnlyTheirOwnValues() async throws {
        let fixture = CollectionExportFieldFixture.watched
        for mask in 0..<8 {
            let names = mask & 1 != 0
            let comments = mask & 2 != 0
            let locations = mask & 4 != 0
            let options = CollectionExportOptions(movies: .watched, ratings: .all,
                                                  reviewerNames: names, comments: comments, locations: locations)
            let document = try await CollectionExportFieldFixture.document(watched: [fixture], options: options)
            let film = try #require(document.films.first)
            let row = try #require(film.ratings.first)
            #expect(film.watchedLocation == (locations ? "  Saal 2  " : nil))
            #expect(row.reviewerName == (names ? "  Rene\u{301}  " : nil))
            #expect(row.comment == (comments ? "  „Cafe\u{301}“ ☕️\r\n\n\tZweite Zeile 🎞️  " : nil))
            #expect(row.profileKey == "P000001")
        }
    }
}
#endif
