#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

struct CollectionExportCSVTextTests {
    private typealias Fixture = CollectionExportCSVTextFixture

    @Test(arguments: [CollectionExportCSVSeparator.comma, .semicolon])
    func formulaStartsRemainProtectedAfterInvisibleLeadingCharacters(separator: CollectionExportCSVSeparator) async throws {
        let prefixes = ["", "  ", "\u{00A0}\u{2003}", "\u{FEFF}", "\u{200B}\u{2060}", " \u{034F}\u{200D} "]
        let starts = ["=", "+", "-", "@", "＝", "＋", "－", "＠", "\t", "\r", "\n"]
        for prefix in prefixes {
            for start in starts {
                let value = prefix + start + "Echo"
                try await checkText(value, expected: "TMC_TEXT|" + value, separator: separator)
            }
        }
    }

    @Test(arguments: [CollectionExportCSVSeparator.comma, .semicolon])
    func addsExactlyOnePrefixAndPreservesOrdinaryText(separator: CollectionExportCSVSeparator) async throws {
        for value in ["", "TMC_TEXT|", "TMC_TEXT|=A", "TMC_TEXT|TMC_TEXT|B", "TMC_TEXT|\u{301}A", "=\u{301}1"] {
            try await checkText(value, expected: "TMC_TEXT|" + value, separator: separator)
        }
        let ordinary = [
            "  ", "  1998/99 ", "A=B + C-D @E", "A TMC_TEXT|", "a\tb", "A\rB\nC\r\nD",
            "„Spiel“; \"Ja\", \"Nein\" 👨‍👩‍👧‍👦 e\u{301} \\ / ", "Zwei\",=1;\"Felder"
        ]
        for value in ordinary {
            try await checkText(value, expected: value, separator: separator)
        }
    }

    @Test(arguments: [CollectionExportCSVSeparator.comma, .semicolon])
    func anEmptyRatingAndAnEmptyCommentHaveDifferentCells(separator: CollectionExportCSVSeparator) async throws {
        let ratings = [
            Fixture.unscored("R000001", comment: nil),
            Fixture.unscored("R000002", comment: "")
        ]
        let input = Fixture.document("", genres: [], ratings: ratings, showNames: false)
        let rows = try await read(input, separator: separator)
        try #require(rows.count == 2)
        #expect(rows.map { $0[9] } == ["rating", "rating"])
        #expect(rows.map { $0[22] } == ["R000001", "R000002"])
        #expect(rows.map { $0[34] } == ["", "TMC_TEXT|"])
        for row in rows {
            #expect(row[17] == "TMC_TEXT|")
            #expect(row[19] == "[]")
            #expect(row[20] == "")
            #expect(row[21] == "")
            #expect(row[23..<34].allSatisfy { $0.isEmpty })
        }
    }

    @Test(arguments: [CollectionExportCSVSeparator.comma, .semicolon])
    func listCellsContainCompactJSONWithUnmarkedMembers(separator: CollectionExportCSVSeparator) async throws {
        let genres = ["=A", "", "TMC_TEXT|", "D;E,F"]
        let directors = ["\"Zoe\u{308}\"", "X\r\nY", "A\tB"]
        let cast = ["🎬", "R\\S", "U\nV", "W\rX"]
        let input = Fixture.document(genres: genres, directors: directors, cast: cast)
        let rows = try await read(input, separator: separator)
        let row = try #require(rows.first)
        #expect(row[19] == #"["=A","","TMC_TEXT|","D;E,F"]"#)
        #expect(row[20] == "[\"\\\"Zoe\u{308}\\\"\",\"X\\r\\nY\",\"A\\tB\"]")
        #expect(row[21] == #"["🎬","R\\S","U\nV","W\rX"]"#)
    }

    private func checkText(_ value: String, expected: String, separator: CollectionExportCSVSeparator) async throws {
        let rows = try await read(Fixture.document(value), separator: separator)
        try #require(rows.count == 1)
        let row = rows[0]
        for column in [12, 13, 17, 24, 34] {
            #expect(Data(row[column].utf8) == Data(expected.utf8))
        }
        #expect(row[26] == "-7")
        #expect(row[27] == "0")
        #expect(row[28] == "-2")
        #expect(row[29] == "")
    }

    private func read(
        _ input: CollectionExportDocument, separator: CollectionExportCSVSeparator
    ) async throws -> [[String]] {
        let delimiter: UInt8 = separator == .comma ? 44 : 59
        let file = try await CollectionExportCSV.encode(input, separator: separator)
        let rows = try CollectionExportCSVReader.rows(file.data, delimiter: delimiter)
        try #require(rows.allSatisfy { $0.count == 35 })
        let decoded = try CollectionExportCSVReader.document(file.data, delimiter: delimiter)
        let json = try await CollectionExportJSON.encode(input)
        let reference = try CollectionExportJSONReader.read(json.data)
        #expect(decoded == input)
        #expect(reference == input)
        let expected = input.films.flatMap(\.ratings).compactMap(\.comment).map { Data($0.utf8) }
        let csvBytes = decoded.films.flatMap(\.ratings).compactMap(\.comment).map { Data($0.utf8) }
        let jsonBytes = reference.films.flatMap(\.ratings).compactMap(\.comment).map { Data($0.utf8) }
        #expect(csvBytes == expected)
        #expect(jsonBytes == expected)
        return rows
    }
}
#endif
