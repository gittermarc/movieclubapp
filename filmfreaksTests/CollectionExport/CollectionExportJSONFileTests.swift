#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

struct CollectionExportJSONFileTests {
    private typealias Example = CollectionExportJSONExample

    @Test func matchesTheDocumentedReferenceByteForByte() async throws {
        let document = Example.document()
        let expected = Data(Example.reference.utf8)
        let file = try await CollectionExportJSON.encode(document)
        #expect(file.format == .json)
        #expect(file.fileExtension == "json")
        #expect(file.suggestedFilename == "Sammlung.json")
        #expect(file.byteCount == expected.count)
        #expect(file.data == expected)
        let decoded = try CollectionExportJSONReader.read(file.data)
        #expect(decoded == document)
    }

    @Test func emptyCollectionIsACompleteDocument() async throws {
        let document = CollectionExportDocument(
            schemaVersion: 1, exportedAt: "2026-09-30T12:00:00.000Z", timeZone: "UTC",
            selection: try CollectionExportOptions().resolved(), films: []
        )
        let file = try await CollectionExportJSON.encode(document)
        let decoded = try CollectionExportJSONReader.read(file.data)
        #expect(decoded == document)
        #expect(decoded.films.isEmpty)
    }

    @Test func byteLimitIncludesEscapingAndUTF8UpToTheLastBrace() async throws {
        let document = Example.document()
        let count = Example.reference.utf8.count
        let exact = try await CollectionExportJSON.encode(document, byteLimit: count)
        #expect(exact.data == Data(Example.reference.utf8))
        for limit in [count - 1, 0, -1, Int.min] {
            await #expect(throws: CollectionExportFileError.byteLimitExceeded) {
                _ = try await CollectionExportJSON.encode(document, byteLimit: limit)
            }
        }
        let largeLimit = try await CollectionExportJSON.encode(document, byteLimit: Int.max)
        #expect(largeLimit == exact)
        #expect(CollectionExportFile.defaultByteLimit == 33_554_432)
    }

    @Test func escapedControlBytesAndSplitMultibyteScalarsCrossBlockBoundaries() async throws {
        let comment = String(repeating: "\u{0}🎬\n\\", count: 2_049)
        let document = Example.document(comment: comment)
        // Each group consumes 6 + 4 + 2 + 2 bytes. The rest of the hand-written file is fixed.
        let original = #"=Echo\n\"Ja\" \\ 🎬"#
        let count = Example.reference.utf8.count - original.utf8.count + 2_049 * 14
        await #expect(throws: CollectionExportFileError.byteLimitExceeded) {
            _ = try await CollectionExportJSON.encode(document, byteLimit: count - 1)
        }
        let file = try await CollectionExportJSON.encode(document, byteLimit: count)
        let decoded = try CollectionExportJSONReader.read(file.data)
        let text = try #require(decoded.films.first?.ratings.first?.comment)
        #expect(Data(text.utf8) == Data(comment.utf8))
        #expect(file.byteCount == count)
    }

    @Test func invalidVersionTimeAndConflictingConsentFailClosed() async {
        let invalid = [
            Example.document(version: 2),
            Example.document(exportedAt: "2026-09-30T12:00:00Z"),
            Example.document(comment: "PRIVATE-COMMENT", allowComment: false)
        ]
        for document in invalid {
            await #expect(throws: CollectionExportFileError.encodingFailed) {
                _ = try await CollectionExportJSON.encode(document)
            }
        }
    }

    @MainActor
    @Test func cancellationBeforeEntryNeverReturnsAFile() async {
        // The child cannot start on this actor before the parent suspends.
        let job = Task { @MainActor in
            try await CollectionExportJSON.encode(Example.document())
        }
        job.cancel()
        await #expect(throws: CollectionExportFileError.cancelled) { _ = try await job.value }
    }
}
#endif
