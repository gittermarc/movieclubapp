#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Correctness only. No timing, measurement seed, metric collector or disk manifest.
@MainActor
struct CollectionExportRecipeTests {
    private let options = CollectionExportOptions(
        movies: .both, ratings: .all, backlogDecision: .include,
        reviewerNames: true, comments: true, locations: true
    )

    @Test(arguments: [CollectionExportFormat.json, .csv(.semicolon), .csv(.comma)])
    func oneHundredMoviesKeepAllPublishedPositions(format: CollectionExportFormat) async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        let group = YearInReviewHistory.group
        let split = PerformanceCollection.watchedCount(100)
        try #require(split == 80)
        let watched = PerformanceCollection.movies(indices: 0..<split, groupID: group, watched: true)
        let backlog = PerformanceCollection.movies(indices: split..<100, groupID: group, watched: false)
        stores.publish(watched: watched, backlog: backlog, members: PerformanceCollection.members)
        let opening = stores.openExport()
        defer { opening.close() }
        let (preview, file) = try await opening.checkedExport(options: options, format: format)
        #expect(preview.watchedCount == 80 && preview.backlogCount == 20)
        #expect(preview.ratingCount == 234)
        #expect(preview.filmsWithRatings == 68 && preview.filmsWithoutRatings == 32)
        let decoded: CollectionExportDocument
        switch format {
        case .json:
            #expect(preview.csvDataRows == nil)
            decoded = try CollectionExportJSONReader.read(file.data)
        case .csv(let separator):
            let delimiter: UInt8 = separator == .comma ? 44 : 59
            let rows = try CollectionExportCSVReader.rows(file.data, delimiter: delimiter)
            #expect(preview.csvDataRows == 266 && rows.count == 266)
            #expect(rows.filter { $0[9] == "rating" }.count == 234)
            #expect(rows.filter { $0[9] == "movie" }.count == 32)
            decoded = try CollectionExportCSVReader.document(file.data, delimiter: delimiter)
        }
        try checkContents(decoded, against: watched + backlog)
        let tiny = stores.openExport(byteLimit: 512)
        defer { tiny.close() }
        tiny.configure(options: options, format: format, generation: tiny.generation)
        tiny.prepare(generation: tiny.generation)
        await tiny.task?.value
        #expect(tiny.state == .failed(.byteLimitExceeded))
        #expect(tiny.preview == nil)
        #expect(!tiny.confirm(generation: tiny.generation))
        #expect(tiny.file(generation: tiny.generation) == nil)
        let originalIntact = opening.file(generation: opening.generation)?.data == file.data
        #expect(originalIntact)
    }

    private func checkContents(_ document: CollectionExportDocument, against source: [Movie]) throws {
        let films = document.films
        try #require(films.count == 100 && source.count == 100)
        #expect(Set(films.map(\.filmKey)).count == 100)
        #expect(films.prefix(80).allSatisfy { $0.list == .watched })
        #expect(films.suffix(20).allSatisfy { $0.list == .backlog && $0.ratings.isEmpty })
        #expect(films.prefix(80).filter { $0.watchedDate == nil && $0.watchedDay == nil }.count == 16)
        let rows = films.flatMap(\.ratings)
        #expect(rows.count == 234 && Set(rows.map(\.ratingKey)).count == 234)
        let empty = CollectionExportScores(action: nil, suspense: nil, emotion: nil, humor: nil,
                                           music: nil, ambition: nil, erotic: nil)
        let texts = rows.filter { $0.scores == empty && $0.fazitScore == nil && $0.comment != nil }
        #expect(texts.count == 45)
        for (index, film) in films.enumerated() {
            let movie = source[index]
            #expect(film.tmdbId == 8_100_000 + index)
            #expect(film.title == movie.title && film.watchedLocation == movie.watchedLocation)
            #expect((film.watchedDate == nil) == (movie.watchedDate == nil))
            #expect(film.ratings.count == movie.ratings.count)
            for (row, rating) in zip(film.ratings, movie.ratings) {
                #expect(row.reviewerName == rating.reviewerName && row.profileKey != nil)
                #expect(row.comment == rating.comment && row.fazitScore == rating.fazitScore)
                #expect(row.scores.action == rating.scores[.action])
                #expect(row.scores.music == rating.scores[.music])
                #expect(row.scores.suspense == rating.scores[.suspense])
            }
        }
    }
}
#endif
