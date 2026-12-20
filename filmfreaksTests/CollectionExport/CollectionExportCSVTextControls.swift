#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

extension CollectionExportCSVTextTests {
    @Test(arguments: [CollectionExportCSVSeparator.comma, .semicolon])
    func rejectsUnsupportedControlsEvenInTheLastComment(separator: CollectionExportCSVSeparator) async throws {
        let points = Array(0..<32) + Array(127..<160)
        for point in points where ![9, 10, 13].contains(point) {
            let scalar = try #require(Unicode.Scalar(point))
            let value = "=Beginn" + String(scalar) + "Ende"
            let rows = [
                CollectionExportCSVTextFixture.unscored("R000001", comment: "Vorher"),
                CollectionExportCSVTextFixture.unscored("R000002", comment: value)
            ]
            let input = CollectionExportCSVTextFixture.document(ratings: rows, showNames: false)
            try await requireJSONOnly(input, separator: separator)
        }
    }

    @Test(arguments: [CollectionExportCSVSeparator.comma, .semicolon])
    func rejectsControlsInsideListMembersBeforeJSONEscaping(separator: CollectionExportCSVSeparator) async throws {
        typealias Source = CollectionExportCSVTextFixture
        let documents = [
            Source.document(genres: ["Drama", "X\u{0}Y"]),
            Source.document(directors: ["A\u{1F}B"]),
            Source.document(cast: ["A", "\u{7F}"]),
            Source.document(cast: ["\u{85}Z"])
        ]
        for input in documents {
            try await requireJSONOnly(input, separator: separator)
        }
    }

    private func requireJSONOnly(
        _ input: CollectionExportDocument, separator: CollectionExportCSVSeparator
    ) async throws {
        await #expect(throws: CollectionExportFileError.unsupportedCSVText) {
            _ = try await CollectionExportCSV.encode(input, separator: separator)
        }
        let file = try await CollectionExportJSON.encode(input)
        let decoded = try CollectionExportJSONReader.read(file.data)
        #expect(decoded == input)
    }
}
#endif
