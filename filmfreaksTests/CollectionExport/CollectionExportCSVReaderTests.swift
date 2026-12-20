#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

struct CollectionExportCSVReaderTests {
    private typealias Reader = CollectionExportCSVReader
    private let bom = "\u{FEFF}"

    private var sample: [String] {
        [
            "1", "2026-09-30T12:00:00.000Z", "UTC", "watched", "all", "false", "true", "true", "false",
            "rating", "F000001", "watched", "Zoë", "1998", "27", "", "", "", "", #"["A,B"]"#, "[]", "",
            "R000001", "P000001", "TMC_TEXT|", "", "8", "0", "3", "", "", "", "", "", "TMC_TEXT|=A,\r\n\"B\""
        ]
    }

    private func line(_ fields: [String]) -> String {
        fields.map { "\"" + $0.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
            .joined(separator: ",") + "\r\n"
    }

    private var header: String { bom + line(Reader.columns) }

    @Test func requiresOneBOMExactHeaderQuotesWidthAndFinalCRLF() throws {
        let head = header
        let valid = head + line(sample)
        let parsed = try Reader.rows(Data(valid.utf8), delimiter: 44)
        #expect(parsed == [sample])
        let invalid = [
            String(valid.dropFirst()), bom + valid, head + line(Array(sample.dropLast())),
            head + line(sample + ["extra"]), valid.replacingOccurrences(of: "\"year\"", with: "year"),
            valid.replacingOccurrences(of: "\"year\"", with: "\"internalId\""),
            head + line(sample).replacingOccurrences(of: "\"Zoë\"", with: "\"Z\"oë\""),
            String(decoding: valid.utf8.dropLast(2), as: UTF8.self) + "\n"
        ]
        for value in invalid {
            #expect(throws: (any Error).self) { _ = try Reader.rows(Data(value.utf8), delimiter: 44) }
        }
        #expect(throws: (any Error).self) { _ = try Reader.rows(Data(valid.utf8), delimiter: 59) }
    }

    @Test func rejectsInvalidScalarTypesAndListShapes() throws {
        let valid = try Reader.document(Data((header + line(sample)).utf8), delimiter: 44)
        let film = try #require(valid.films.first)
        #expect(film.genres == ["A,B"])
        #expect(film.ratings.first?.reviewerName == "")
        #expect(film.ratings.first?.comment == "=A,\r\n\"B\"")
        #expect(film.ratings.first?.scores.action == 0)
        let cases = [(0, "true"), (1, "2026-09-30T12:00:00Z"), (7, "1"), (14, "0"),
                     (19, "[1]"), (20, "null"), (26, "1.5"), (27, "TMC_TEXT|-1"), (28, "01")]
        for (index, replacement) in cases {
            var changed = sample
            changed[index] = replacement
            let data = Data((header + line(changed)).utf8)
            #expect(throws: (any Error).self) { _ = try Reader.document(data, delimiter: 44) }
        }
    }

    @Test func rejectsConflictingRepeatedFilmsKeysAndMovieRowsWithRatings() throws {
        var next = sample
        next[22] = "R000002"
        let first = header + line(sample)
        let valid = try Reader.document(Data((first + line(next)).utf8), delimiter: 44)
        #expect(valid.films.count == 1)
        #expect(valid.films.first?.ratings.count == 2)
        let cases = [(2, "GMT"), (9, "movie"), (10, "F000003"), (12, "Zoe\u{308}"),
                     (13, "1999"), (22, "R000001"), (23, "P000003")]
        for (index, replacement) in cases {
            var changed = next
            changed[index] = replacement
            let data = Data((first + line(changed)).utf8)
            #expect(throws: (any Error).self) { _ = try Reader.document(data, delimiter: 44) }
        }
        var movie = sample
        movie[9] = "movie"
        let data = Data((header + line(movie)).utf8)
        #expect(throws: (any Error).self) { _ = try Reader.document(data, delimiter: 44) }
    }
}
#endif
