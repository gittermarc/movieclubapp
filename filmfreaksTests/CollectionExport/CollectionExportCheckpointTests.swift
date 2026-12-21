#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportCheckpointTests {
    /// Initial gate, after validation, after projection, after encoding.
    /// The last case must withhold even a complete real file.
    @Test(arguments: [1, 2, 3, 4], [CollectionExportFormat.json, .csv(.semicolon), .csv(.comma)])
    func losingAuthorizationStopsAtTheFirstFailedCheck(
        checkpoint: Int, format: CollectionExportFormat
    ) async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: YearInReviewHistory.watched, backlog: CollectionExportHistory.backlog)
        let source = try stores.capture().get()
        let clock = try CollectionExportProjectionFixture.time()
        let checks = TestEventCounter()
        let writes = TestEventCounter()
        let writer = CollectionExportWriter { document, output, budget in
            let file = try await CollectionExportWriter.standard.encode(document, output, budget)
            writes.increment()
            return file
        }
        let options = CollectionExportOptions(
            ratings: .all, backlogDecision: .include, reviewerNames: true, comments: true, locations: true
        )
        do {
            _ = try await CollectionExportPreparation.prepare(
                source: source, options: options, format: format, time: clock,
                writer: writer, byteLimit: CollectionExportFile.defaultByteLimit
            ) {
                checks.increment()
                return checks.value != checkpoint
            }
            Issue.record("Die widerrufene Vorbereitung wurde nicht abgebrochen.")
        } catch is CancellationError {
            #expect(checks.value == checkpoint)
            let expectedWrites = checkpoint == 4 ? 1 : 0
            #expect(writes.value == expectedWrites)
            #expect(stores.current(source))
        }
    }
}
#endif
