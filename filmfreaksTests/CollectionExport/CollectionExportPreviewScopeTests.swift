#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportPreviewScopeTests {
    private typealias Club = YearInReviewHistory

    @Test func onlyEmittedCSVCellsContributeToTheMarkerCount() async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        var movie = Club.film(90, "\u{FEFF}=Echo", nil, [
            Club.row(91, Club.a, -2, name: "@Name", comment: "TMC_TEXT|=A\r\nB"),
            Club.row(92, Club.b, nil, comment: "")
        ], genre: "@Genre")
        movie.year = "-7"
        movie.watchedLocation = ""
        stores.publish(watched: [movie])
        let opening = stores.openExport()
        defer { opening.close() }
        let options = CollectionExportOptions(
            movies: .watched, ratings: .all, reviewerNames: true, comments: true, locations: true
        )
        let csv = try await opening.checkedExport(options: options, format: .csv(.semicolon))
        let rows = try CollectionExportCSVReader.rows(csv.file.data, delimiter: 59)
        try #require(rows.count == 2)
        #expect(csv.preview.csvDataRows == 2)
        #expect(csv.preview.filmsWithRatings == 1)
        // Two titles, two years, two locations, one name and two comments.
        let marked = rows.flatMap { $0 }.filter { $0.hasPrefix("TMC_TEXT|") }
        #expect(marked.count == 9)
        #expect(csv.preview.markedTextCells == marked.count)
        #expect(csv.preview.notices.contains { $0.contains("TMC_TEXT|") })
        #expect(rows[0][26] == "-2")
        #expect(rows[0][19] == #"["@Genre"]"#)
        #expect(rows[0][34] == "TMC_TEXT|TMC_TEXT|=A\r\nB")
        #expect(rows[1][34] == "TMC_TEXT|")
        let json = try await opening.checkedExport(options: options, format: .json)
        #expect(json.preview.markedTextCells == 0)
        #expect(!json.preview.notices.contains { $0.contains("TMC_TEXT|") })
        #expect(json.preview.csvDataRows == nil)
        let fromJSON = try CollectionExportJSONReader.read(json.file.data)
        let fromCSV = try CollectionExportCSVReader.document(csv.file.data, delimiter: 59)
        #expect(fromJSON == fromCSV)
        #expect(fromJSON.films.first?.title == "\u{FEFF}=Echo")
    }

    @Test func withheldTextAndHiddenBacklogRowsCannotAffectThePreviewOrFile() async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        let watched = Club.film(90, "Original", nil, [Club.row(91, Club.a, 7)])
        let backlog = Club.film(92, "Später", nil)
        let options = CollectionExportOptions(ratings: .all, backlogDecision: .exclude)
        @MainActor func run(_ film: Movie, _ pending: Movie) async throws -> (CollectionExportPreview, CollectionExportFile) {
            stores.publish(watched: [film], backlog: [pending])
            let opening = stores.openExport()
            defer { opening.close() }
            return try await opening.checkedExport(options: options, format: .csv(.comma))
        }
        let (original, file) = try await run(watched, backlog)
        var altered = watched
        altered.watchedLocation = "@Ausgelassen"
        altered.ratings[0].reviewerName = "=Ausgelassen"
        altered.ratings[0].comment = "Ausgelassen\u{0}"
        var hidden = backlog
        hidden.ratings = [Club.row(93, Club.a, 1, comment: "=Privat"), Club.row(94, Club.b, 8, comment: "\u{0}")]
        let (preview, changed) = try await run(altered, hidden)
        #expect(preview == original)
        #expect(changed.data == file.data)
        #expect(preview.excludedBacklogRatings)
        #expect(!preview.reducedToFilmsOnly)
        #expect(preview.notices.contains { $0.contains("Backlog") })
        #expect(preview.includedFields.isEmpty)
        #expect(preview.watchedCount == 1)
        #expect(preview.backlogCount == 1)
        #expect(preview.ratingCount == 1)
        #expect(preview.csvDataRows == 2)
        #expect(preview.markedTextCells == 0)
        let document = try CollectionExportCSVReader.document(changed.data, delimiter: 44)
        #expect(document.selection == preview.selection)
        #expect(document.films.map { $0.ratings.count } == [1, 0])
        #expect(document.films.first?.watchedLocation == nil)
        #expect(document.films.first?.ratings.first?.reviewerName == nil)
        #expect(document.films.first?.ratings.first?.comment == nil)
    }
}
#endif
