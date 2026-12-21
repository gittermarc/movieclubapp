#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Read by the requested format, never the format claimed by the writer.
enum CollectionExportReferenceFile {
    static func check(
        _ file: CollectionExportFile, format: CollectionExportFormat,
        frozen: CollectionExportDocument, expected: CollectionExportDocument
    ) throws {
        let decoded: CollectionExportDocument
        switch format {
        case .json:
            #expect(file.format == .json && file.separator == nil)
            decoded = try CollectionExportJSONReader.read(file.data)
        case .csv(let separator):
            #expect(file.format == .csv && file.separator == separator)
            let delimiter: UInt8 = separator == .comma ? 44 : 59
            decoded = try CollectionExportCSVReader.document(file.data, delimiter: delimiter)
            let rows = try CollectionExportCSVReader.rows(file.data, delimiter: delimiter)
            checkRows(rows, expected: expected)
        }

        // Swift String equality alone would allow a change of Unicode normalization.
        let modelMatches = frozen == expected && textBytes(frozen) == textBytes(expected)
        let fileMatches = decoded == expected && textBytes(decoded) == textBytes(expected)
        #expect(modelMatches, "projection \(expected.selection)")
        #expect(fileMatches, "file \(expected.selection)")
        #expect(decoded == frozen)
    }

    private static func textBytes(_ document: CollectionExportDocument) -> [Data?] {
        var values: [String?] = []
        for film in document.films {
            values += [film.title, film.year, film.watchedLocation]
            for rating in film.ratings {
                values += [rating.reviewerName, rating.comment]
            }
        }
        return values.map { value in value.map { Data($0.utf8) } }
    }

    private static func checkRows(_ rows: [[String]], expected: CollectionExportDocument) {
        let grant = expected.selection
        let permissions = [
            grant.movies.rawValue, grant.ratings.rawValue, String(grant.backlogRatings),
            String(grant.reviewerNames), String(grant.comments), String(grant.locations)
        ]
        var positions: [[String]] = []
        for film in expected.films {
            if film.ratings.isEmpty {
                positions.append(["movie", film.filmKey, "", ""])
            }
            for rating in film.ratings {
                positions.append(["rating", film.filmKey, rating.ratingKey, rating.profileKey ?? ""])
            }
        }
        // The strict reader has already checked all 35 columns in every logical record.
        let actual = rows.map { [$0[9], $0[10], $0[22], $0[23]] }
        let permissionsMatch = rows.allSatisfy { Array($0[3..<9]) == permissions }
        #expect(permissionsMatch)
        #expect(actual == positions)
        #expect(Set(rows.map { $0[10] }).count == expected.films.count)
    }
}
#endif
