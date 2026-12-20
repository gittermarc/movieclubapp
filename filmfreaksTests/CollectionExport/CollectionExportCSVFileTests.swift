#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

struct CollectionExportCSVFileTests {
    private typealias Reader = CollectionExportCSVReader
    private typealias Example = CollectionExportJSONExample

    private func reference(_ separator: CollectionExportCSVSeparator, includeRow: Bool) -> Data {
        let delimiter = separator == .comma ? "," : ";"
        func line(_ fields: [String]) -> String {
            fields.map { "\"" + $0.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
                .joined(separator: delimiter) + "\r\n"
        }
        let fields = [
            "1", "2026-09-30T12:00:00.000Z", "Europe/Berlin", "watched", "all", "false", "false", "true", "false",
            "rating", "F000001", "watched", "März 🎬", "1998/99", "27", "2025-12-31T23:15:00.125Z", "2026-01-01",
            "", "", #"["Drama"]"#, "[]", "", "R000001", "P000001", "", "", "8", "0", "3", "", "", "2", "", "",
            "TMC_TEXT|=Echo\n\"Ja\" \\ 🎬"
        ]
        let text = "\u{FEFF}" + line(Reader.columns) + (includeRow ? line(fields) : "")
        return Data(text.utf8)
    }

    @Test(arguments: [CollectionExportCSVSeparator.comma, .semicolon])
    func referenceIsStableThroughTheLastByte(separator: CollectionExportCSVSeparator) async throws {
        let input = Example.document()
        let expected = reference(separator, includeRow: true)
        try #require(expected.count == 699)
        let file = try await CollectionExportCSV.encode(input, separator: separator, byteLimit: 699)
        #expect(file.format == .csv)
        #expect(file.fileExtension == "csv")
        #expect(file.suggestedFilename == "Sammlung.csv")
        #expect(file.data == expected)
        let repeated = try await CollectionExportCSV.encode(input, separator: separator)
        #expect(repeated == file)
        let restored = try Reader.document(file.data, delimiter: separator == .comma ? 44 : 59)
        #expect(restored == input)
        let json = try await CollectionExportJSON.encode(restored)
        #expect(json.data == Data(Example.reference.utf8))
        for limit in [698, 0, -1, Int.min] {
            await #expect(throws: CollectionExportFileError.byteLimitExceeded) {
                _ = try await CollectionExportCSV.encode(input, separator: separator, byteLimit: limit)
            }
        }
    }

    @Test(arguments: [CollectionExportCSVSeparator.comma, .semicolon])
    func emptyDocumentIsOnlyBOMHeaderAndCRLF(separator: CollectionExportCSVSeparator) async throws {
        let input = CollectionExportDocument(
            schemaVersion: 1, exportedAt: "2026-09-30T12:00:00.000Z", timeZone: "UTC",
            selection: try CollectionExportOptions().resolved(), films: []
        )
        let file = try await CollectionExportCSV.encode(input, separator: separator, byteLimit: 394)
        let expected = reference(separator, includeRow: false)
        #expect(file.byteCount == 394)
        #expect(file.data == expected)
        let rows = try Reader.rows(file.data, delimiter: separator == .comma ? 44 : 59)
        #expect(rows.isEmpty)
        await #expect(throws: CollectionExportFileError.byteLimitExceeded) {
            _ = try await CollectionExportCSV.encode(input, separator: separator, byteLimit: 393)
        }
    }

    @Test(arguments: [CollectionExportCSVSeparator.comma, .semicolon])
    func fileBoundariesAgreeOnInvalidProjections(separator: CollectionExportCSVSeparator) async {
        let samples = [
            Example.document(version: 2), Example.document(exportedAt: "2026-09-30T12:00:00Z"),
            Example.document(comment: "PRIVATE", allowComment: false)
        ]
        for input in samples {
            await #expect(throws: CollectionExportFileError.encodingFailed) {
                _ = try await CollectionExportCSV.encode(input, separator: separator)
            }
            await #expect(throws: CollectionExportFileError.encodingFailed) {
                _ = try await CollectionExportJSON.encode(input)
            }
        }
        let hint = CollectionExportFileError.unsupportedCSVText.localizedDescription
        #expect(hint.contains("JSON"))
        #expect(!hint.contains("PRIVATE"))
    }
}
#endif
