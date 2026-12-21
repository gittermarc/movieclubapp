#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportPreparedErrorTests {
    private typealias Club = YearInReviewHistory

    @Test(arguments: [CollectionExportFormat.json, .csv(.semicolon), .csv(.comma)])
    func oneMissingByteLeavesOnlyTheRequestedChoice(format: CollectionExportFormat) async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: Club.watched)
        let options = CollectionExportOptions(movies: .watched, ratings: .all, comments: true)
        let normal = stores.openExport()
        defer { normal.close() }
        let result = try await normal.checkedExport(options: options, format: format)
        let limit = result.file.data.count - 1
        let limited = stores.openExport(byteLimit: limit)
        defer { limited.close() }
        limited.configure(options: options, format: format, generation: limited.generation)
        limited.prepare(generation: limited.generation)
        await limited.task?.value
        #expect(limited.state == .failed(.byteLimitExceeded))
        #expect(limited.options == options)
        #expect(limited.format == format)
        #expect(limited.preview == nil)
        #expect(!limited.confirm(generation: limited.generation))
        #expect(limited.file(generation: limited.generation) == nil)
        // The failure belongs to the second opening only.
        #expect(normal.file(generation: normal.generation) == result.file)
    }

    @Test func unsupportedTextNeedsAnExplicitNewRequestForJSON() async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        let comment = "PRIVAT\u{0}ENDE"
        let film = Club.film(90, "Abend", nil, [Club.row(91, Club.a, 7, comment: comment)])
        stores.publish(watched: [film])
        let opening = stores.openExport()
        defer { opening.close() }
        let options = CollectionExportOptions(movies: .watched, ratings: .all, comments: true)
        opening.configure(options: options, format: .csv(.semicolon), generation: opening.generation)
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        #expect(opening.state == .failed(.unsupportedCSVText))
        let message = CollectionExportProblem.unsupportedCSVText.message
        #expect(message.contains("JSON"))
        #expect(!message.contains("PRIVAT"))
        #expect(opening.options == options)
        #expect(opening.format == .csv(.semicolon))
        #expect(opening.preview == nil)
        #expect(opening.file(generation: opening.generation) == nil)
        opening.configure(options: options, format: .json, generation: opening.generation)
        #expect(opening.state == .initial)
        #expect(opening.preview == nil)
        let json = try await opening.checkedExport(options: options, format: .json)
        let decoded = try CollectionExportJSONReader.read(json.file.data)
        #expect(decoded.films.first?.ratings.first?.comment == comment)
    }

    @Test func anInjectedWriterCannotPublishAnotherDialectOrIgnoreTheBudget() async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: Club.watched)
        let scenarios: [(CollectionExportFormat, Int, CollectionExportProblem)] = [
            (.csv(.comma), CollectionExportFile.defaultByteLimit, .encodingFailed),
            (.json, CollectionExportFile.defaultByteLimit, .encodingFailed),
            (.csv(.semicolon), 1, .byteLimitExceeded)
        ]
        for (replacement, limit, problem) in scenarios {
            let calls = TestEventCounter()
            let writer = CollectionExportWriter { document, _, _ in
                calls.increment()
                return try await CollectionExportWriter.standard.encode(
                    document, replacement, CollectionExportFile.defaultByteLimit
                )
            }
            let opening = stores.openExport(writer: writer, byteLimit: limit)
            defer { opening.close() }
            opening.configure(options: CollectionExportOptions(), format: .csv(.semicolon), generation: opening.generation)
            opening.prepare(generation: opening.generation)
            await opening.task?.value
            #expect(calls.value == 1)
            #expect(opening.state == .failed(problem))
            #expect(opening.preview == nil)
            #expect(!opening.confirm(generation: opening.generation))
            #expect(opening.file(generation: opening.generation) == nil)
        }
    }
}
#endif
