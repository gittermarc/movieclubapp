#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportSelectionFileTests {
    @Test(arguments: [CollectionExportFormat.json, .csv(.semicolon), .csv(.comma)])
    func fullSelectionAndExplicitExclusionMatchTheRealBytes(format: CollectionExportFormat) async throws {
        let fixture = try await CollectionExportRaceSetup()
        defer { try? fixture.stores.resources.dispose() }
        let opening = fixture.stores.openExport()
        defer { opening.close() }
        opening.choose(.full, generation: opening.generation)
        opening.choose(.locations, generation: opening.generation)
        opening.choose(.format(format), generation: opening.generation)
        #expect(opening.options.needsBacklogDecision && opening.task == nil)
        #expect(opening.preview == nil && !opening.isConfirmed)
        opening.choose(.backlog(.include), generation: opening.generation)
        let complete = try await read(opening, format: format)
        #expect(complete.selection.backlogRatings && complete.selection.locations)
        #expect(complete.films.flatMap(\.ratings).count == 20)
        let comments = complete.films.flatMap(\.ratings).compactMap(\.comment)
        #expect(comments.contains("Nur Text") && comments.contains("Noch einmal sehen"))
        #expect(comments.contains("Früher gesehen"))
        let old = opening.generation
        opening.choose(.comments, generation: old)
        #expect(opening.generation == old && opening.isConfirmed)
        opening.discard(generation: old)
        #expect(opening.file(generation: old) == nil && opening.preview == nil)
        #expect(opening.options == CollectionExportRevocation.sensitive)
        opening.choose(.comments, generation: opening.generation)
        opening.choose(.backlog(.exclude), generation: opening.generation)
        let reduced = try await read(opening, format: format)
        let ratings = reduced.films.flatMap(\.ratings)
        #expect(reduced.selection.reviewerNames && !reduced.selection.comments)
        #expect(!reduced.selection.backlogRatings)
        let remainingComments = ratings.compactMap(\.comment)
        #expect(ratings.count == 19 && remainingComments.isEmpty)
        #expect(reduced.films.filter { $0.list == .backlog }.flatMap(\.ratings).isEmpty)
        #expect(reduced.films.first?.ratings.count == 3)
    }

    private func read(_ opening: CollectionExportOpening, format: CollectionExportFormat) async throws
        -> CollectionExportDocument {
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        let preview = try #require(opening.preview)
        #expect(preview.format == format)
        #expect(preview.watchedCount == 10 && preview.backlogCount == 2)
        #expect(preview.csvDataRows == (format == .json ? nil : 22))
        #expect(opening.file(generation: opening.generation) == nil)
        let confirmed = opening.confirm(generation: opening.generation)
        try #require(confirmed)
        let file = try #require(opening.file(generation: opening.generation))
        #expect(preview.byteCount == file.data.count && preview.byteCount > 0)
        let document: CollectionExportDocument
        switch format {
        case .json: document = try CollectionExportJSONReader.read(file.data)
        case .csv(let separator):
            document = try CollectionExportCSVReader.document(file.data, delimiter: separator == .comma ? 44 : 59)
        }
        #expect(preview.selection == document.selection)
        #expect(preview.ratingCount == document.films.flatMap(\.ratings).count)
        return document
    }
}
#endif
