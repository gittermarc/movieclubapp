#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

struct CollectionExportJSONBOMTests {
    @Test func leadingMarkIsContentInTheExactJSONBytes() async throws {
        let input = CollectionExportJSONExample.document(comment: "\u{FEFF}=Echo")
        var expected = Data(CollectionExportJSONExample.reference.utf8)
        let original = Data(#"=Echo\n\"Ja\" \\ 🎬"#.utf8)
        let range = try #require(expected.range(of: original))
        let content = Data([0xEF, 0xBB, 0xBF]) + Data("=Echo".utf8)
        expected.replaceSubrange(range, with: content)
        let file = try await CollectionExportJSON.encode(input, byteLimit: expected.count)
        #expect(file.data == expected)
        let decoded = try CollectionExportJSONReader.read(file.data)
        let comment = try #require(decoded.films.first?.ratings.first?.comment)
        #expect(Data(comment.utf8) == content)
        #expect(decoded == input)
        let tooSmall = expected.count - 1
        await #expect(throws: CollectionExportFileError.byteLimitExceeded) {
            _ = try await CollectionExportJSON.encode(input, byteLimit: tooSmall)
        }
        let withFileBOM = Data([0xEF, 0xBB, 0xBF]) + expected
        #expect(throws: (any Error).self) { _ = try CollectionExportJSONReader.read(withFileBOM) }
    }

    @Test func escapedMarksStayDistinctFromLiteralEscapesAndEmptyText() throws {
        let source = #"{"\uFEFFk":["\ufeff","\uFEFF\ufeff@","\\uFEFF","","x","\u0301a","a\"b\\"],"flag":true,"n":1}"#
        let raw = try CollectionExportJSONTestParser.read(Data(source.utf8))
        let key = "\u{FEFF}k"
        let object = try CollectionExportJSONReaderObject(raw, keys: [key, "flag", "n"])
        let values = try object.value(key, as: [String].self)
        let expected = ["\u{FEFF}", "\u{FEFF}\u{FEFF}@", #"\uFEFF"#, "", "x", "\u{301}a", "a\"b\\"]
        #expect(values.map { Data($0.utf8) } == expected.map { Data($0.utf8) })
        let flag = try object.flag("flag")
        let number = try object.integer("n")
        #expect(flag)
        #expect(number == 1)
        #expect(throws: (any Error).self) { _ = try object.flag("n") }
        #expect(throws: (any Error).self) { _ = try object.integer("flag") }
    }

    @Test func listMembersRoundTripInJSONAndBothCSVDialects() async throws {
        let names = ["\u{FEFF}", "\u{FEFF}\u{FEFF}=A", "A\u{FEFF}B", #"\uFEFF"#, "\u{034F}Z", "x", "", "a\"b\\", "🎬"]
        let input = CollectionExportCSVTextFixture.document("\u{FEFF}=Echo", genres: names, directors: names, cast: names)
        let file = try await CollectionExportJSON.encode(input)
        let decoded = try CollectionExportJSONReader.read(file.data)
        #expect(decoded == input)
        let expected = names.map { Data($0.utf8) }
        let genres = try #require(decoded.films.first?.genres)
        #expect(genres.map { Data($0.utf8) } == expected)
        for separator in [CollectionExportCSVSeparator.comma, .semicolon] {
            let delimiter: UInt8 = separator == .comma ? 44 : 59
            let csv = try await CollectionExportCSV.encode(input, separator: separator)
            let restored = try CollectionExportCSVReader.document(csv.data, delimiter: delimiter)
            #expect(restored == input)
            let cast = try #require(restored.films.first?.cast)
            #expect(cast.map { Data($0.utf8) } == expected)
        }
        for invalid in [#"["\uFEFF", "A"]"#, #"["\uFEFF",1]"#, #"["\uFEFF","\q"]"#] {
            #expect(throws: (any Error).self) { _ = try CollectionExportCSVReader.names(invalid) }
        }
    }
}
#endif
