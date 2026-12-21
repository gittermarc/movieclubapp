#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension CollectionExportOpening {
    /// Ask the owner for the exact bytes that belong to its visible review.
    func checkedExport(
        options choice: CollectionExportOptions, format output: CollectionExportFormat
    ) async throws -> (preview: CollectionExportPreview, file: CollectionExportFile) {
        configure(options: choice, format: output, generation: generation)
        prepare(generation: generation)
        await task?.value
        let visible = try #require(preview)
        #expect(state == .ready(visible))
        let token = generation
        #expect(file(generation: token) == nil)
        let accepted = confirm(generation: token)
        try #require(accepted)
        let result = try #require(file(generation: token))
        #expect(result.data.count == visible.byteCount)
        #expect(result.suggestedFilename == visible.suggestedFilename)
        #expect(result.separator == visible.separator)
        #expect(result.markedTextCells == visible.markedTextCells)
        #expect(visible.format == output)
        return (visible, result)
    }
}

@MainActor
struct CollectionExportPreparedHistoryTests {
    private typealias Club = YearInReviewHistory

    @Test(arguments: [CollectionExportFormat.json, .csv(.semicolon), .csv(.comma)])
    func confirmedBytesMatchTheReviewedNineteenContributions(format: CollectionExportFormat) async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: Club.watched, members: Club.members)
        stores.users.selectedUser = nil
        let writes = TestEventCounter()
        let writer = CollectionExportWriter { document, output, limit in
            writes.increment()
            return try await CollectionExportWriter.standard.encode(document, output, limit)
        }
        let opening = stores.openExport(writer: writer)
        defer { opening.close() }
        let options = CollectionExportOptions(
            movies: .watched, ratings: .all, reviewerNames: true, comments: true, locations: true
        )
        let (preview, file) = try await opening.checkedExport(options: options, format: format)
        let repeated = try #require(opening.file(generation: opening.generation))
        #expect(repeated.data == file.data)
        #expect(writes.value == 1)

        let decoded: CollectionExportDocument
        switch format {
        case .json:
            #expect(file.format == .json)
            #expect(preview.suggestedFilename == "Sammlung.json")
            #expect(preview.separator == nil)
            #expect(preview.csvDataRows == nil)
            decoded = try CollectionExportJSONReader.read(file.data)
        case .csv(let separator):
            #expect(file.format == .csv)
            #expect(preview.suggestedFilename == "Sammlung.csv")
            #expect(preview.separator == separator)
            let delimiter: UInt8 = separator == .comma ? 44 : 59
            let rows = try CollectionExportCSVReader.rows(file.data, delimiter: delimiter)
            #expect(rows.count == 20)
            #expect(preview.csvDataRows == rows.count)
            #expect(Set(rows.map { $0[10] }).count == 10)
            #expect(rows.filter { $0[9] == "rating" }.count == 19)
            #expect(rows.filter { $0[9] == "movie" }.map { $0[12] } == ["Licht"])
            decoded = try CollectionExportCSVReader.document(file.data, delimiter: delimiter)
        }
        let zone = try #require(TimeZone(secondsFromGMT: 0))
        let reference = CollectionExportJSONHistoryReference.watched(zoneID: zone.identifier)
        #expect(decoded == reference)
        #expect(preview.schemaVersion == decoded.schemaVersion)
        #expect(preview.exportedAt == decoded.exportedAt)
        #expect(preview.timeZone == decoded.timeZone)
        #expect(preview.selection == decoded.selection)
        #expect(preview.watchedCount == 10)
        #expect(preview.backlogCount == 0)
        #expect(preview.filmCount == decoded.films.count)
        #expect(preview.filmsWithRatings == 9)
        #expect(preview.filmsWithoutRatings == 1)
        #expect(preview.ratingCount == decoded.films.flatMap(\.ratings).count)
        #expect(preview.markedTextCells == 0)
        #expect(preview.includedFields == ["Namen der Bewertenden", "Vollständige Kommentare", "Sichtungsorte"])
        #expect(!preview.localNotice.isEmpty)
    }
}
#endif
