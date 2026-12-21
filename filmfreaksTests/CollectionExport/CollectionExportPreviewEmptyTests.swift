#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportPreviewEmptyTests {
    private typealias Club = YearInReviewHistory

    @Test func noSelectedFilmsDoesNotEvenWriteAHeader() async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: Club.watched)
        let calls = TestEventCounter()
        let writer = CollectionExportWriter { document, format, limit in
            calls.increment()
            return try await CollectionExportWriter.standard.encode(document, format, limit)
        }
        let opening = stores.openExport(writer: writer)
        defer { opening.close() }
        let choice = CollectionExportOptions(movies: .backlog)
        for format in [CollectionExportFormat.csv(.comma), .json] {
            opening.configure(options: choice, format: format, generation: opening.generation)
            opening.prepare(generation: opening.generation)
            await opening.task?.value
            #expect(opening.state == .empty)
            #expect(opening.preview == nil)
            #expect(!opening.confirm(generation: opening.generation))
            #expect(opening.file(generation: opening.generation) == nil)
        }
        #expect(calls.value == 0)
        let all = try await opening.checkedExport(options: CollectionExportOptions(), format: .csv(.comma))
        #expect(all.preview.csvDataRows == 10)
        #expect(all.preview.ratingCount == 0)
        #expect(calls.value == 1)
    }

    @Test func noOwnRowsAndExplicitFilmsOnlyAreDistinctSuccessfulReviews() async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: Club.watched, backlog: CollectionExportHistory.backlog)
        stores.users.selectedUser = Club.a
        let opening = stores.openExport()
        defer { opening.close() }
        for decision in [CollectionExportBacklogDecision.include, .exclude] {
            let options = CollectionExportOptions(
                movies: .backlog, ratings: .mine, backlogDecision: decision,
                reviewerNames: true, comments: true, locations: true
            )
            let (preview, file) = try await opening.checkedExport(options: options, format: .csv(.semicolon))
            let rows = try CollectionExportCSVReader.rows(file.data, delimiter: 59)
            let reduced = decision == .exclude
            let audience: CollectionExportRatings = reduced ? .none : .mine
            #expect(preview.reducedToFilmsOnly == reduced)
            #expect(preview.excludedBacklogRatings == reduced)
            #expect(preview.selection.ratings == audience)
            #expect(preview.selection.backlogRatings == !reduced)
            #expect(!preview.selection.locations)
            #expect(preview.includedFields.count == (reduced ? 0 : 2))
            #expect(!preview.notices.isEmpty)
            #expect(preview.watchedCount == 0)
            #expect(preview.backlogCount == 2)
            #expect(preview.filmsWithRatings == 0)
            #expect(preview.filmsWithoutRatings == 2)
            #expect(preview.ratingCount == 0)
            #expect(preview.csvDataRows == 2)
            #expect(rows.map { $0[12] } == ["Matinee", "Nachspiel"])
            #expect(rows.allSatisfy { $0[4] == audience.rawValue && $0[9] == "movie" })
            #expect(rows.allSatisfy { $0.dropFirst(22).allSatisfy { $0.isEmpty } })
        }
    }

    @Test func ambiguousOwnRowsProvideOnlyAWarning() async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        let film = Club.film(90, "Abend", nil, [
            Club.row(91, nil, nil, name: "A", comment: "VERDECKT"), Club.row(92, nil, 7, name: "A")
        ])
        stores.publish(watched: [film])
        stores.users.selectedUser = Club.a
        let opening = stores.openExport()
        defer { opening.close() }
        let choice = CollectionExportOptions(movies: .watched, ratings: .mine, comments: true)
        let result = try await opening.checkedExport(options: choice, format: .json)
        #expect(result.preview.hasAmbiguousOwnRatings)
        #expect(result.preview.ratingCount == 0)
        #expect(!result.preview.notices.contains { $0.contains("VERDECKT") })
        let decoded = try CollectionExportJSONReader.read(result.file.data)
        #expect(decoded.films.first?.ratings.isEmpty == true)
    }
}
#endif
