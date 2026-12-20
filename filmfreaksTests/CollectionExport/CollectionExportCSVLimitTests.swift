#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

struct CollectionExportCSVLimitTests {
    @Test(arguments: [CollectionExportCSVSeparator.comma, .semicolon])
    func longRepeatedFieldsChargeEveryOutputByte(separator: CollectionExportCSVSeparator) async throws {
        typealias Source = CollectionExportCSVTextFixture
        let repetitions = 16_385
        let text = "=" + String(repeating: "🎬\",;\r\nA", count: repetitions)
        let input = Source.document(text, ratings: [
            Source.unscored("R000001", comment: text),
            Source.unscored("R000002", comment: text)
        ], showNames: false)
        // 394 header bytes and two 200-byte records before variable text.
        // Title, year, location and comment each cost marker + '=' + escaped groups.
        let exact = 394 + 2 * 200 + 8 * (10 + 11 * repetitions)
        let file = try await CollectionExportCSV.encode(input, separator: separator, byteLimit: exact)
        #expect(file.byteCount == 1_442_754)
        let delimiter: UInt8 = separator == .comma ? 44 : 59
        let decoded = try CollectionExportCSVReader.document(file.data, delimiter: delimiter)
        let sameFields = decoded == input
        #expect(sameFields)
        let last = try #require(decoded.films.first?.ratings.last?.comment)
        let identical = last.utf8.elementsEqual(text.utf8)
        #expect(identical)
        await #expect(throws: CollectionExportFileError.byteLimitExceeded) {
            _ = try await CollectionExportCSV.encode(input, separator: separator, byteLimit: exact - 1)
        }
    }

    @MainActor
    @Test func cancelledTaskNeverPublishesCSV() async {
        let job = Task { @MainActor in
            try await CollectionExportCSV.encode(CollectionExportJSONExample.document(), separator: .semicolon)
        }
        job.cancel()
        await #expect(throws: CollectionExportFileError.cancelled) { _ = try await job.value }
    }

    @Test(arguments: [1, 2])
    func cancellationInsideBothPassesStopsTheTextScan(pass: Int) async {
        let job = Task { () -> Bool in
            let value = String(repeating: "\u{200B}", count: 8_192) + "=A"
            var current = 0
            var finished = false
            do {
                _ = try CollectionExportBytes.build(format: .csv, byteLimit: 32_768) { output in
                    current += 1
                    if current == pass {
                        withUnsafeCurrentTask { task in
                            if let task { task.cancel() }
                        }
                    }
                    try output.csvText(value)
                    if current == pass { finished = true }
                }
            } catch CollectionExportFileError.cancelled {
                return current == pass && !finished
            } catch {
                return false
            }
            return false
        }
        let stopped = await job.value
        #expect(stopped)
    }
}
#endif
