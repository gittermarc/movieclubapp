#if targetEnvironment(simulator)
import Foundation

/// Independent, strict v1 reader. Delimiters and CRLF have meaning only after a closing quote.
nonisolated enum CollectionExportCSVReader {
    enum Failure: Error {
        case invalidCSV
        case invalidValue
        case invalidRelationship
    }

    static let columns = [
        "schemaVersion", "exportedAt", "timeZone", "movies", "ratings", "backlogRatings", "reviewerNames",
        "comments", "locations", "rowType", "filmKey", "list", "title", "year", "tmdbId", "watchedDate",
        "watchedDay", "watchedLocation", "addedAt", "genres", "directors", "cast", "ratingKey", "profileKey",
        "reviewerName", "updatedAt", "fazitScore", "action", "suspense", "emotion", "humor", "music",
        "ambition", "erotic", "comment"
    ]

    /// Returns unquoted cells, still carrying the literal text marker. The header is checked separately.
    static func rows(_ data: Data, delimiter: UInt8) throws -> [[String]] {
        guard delimiter == 44 || delimiter == 59, data.starts(with: [0xEF, 0xBB, 0xBF]) else {
            throw Failure.invalidCSV
        }
        var cursor = data.index(data.startIndex, offsetBy: 3)
        func take(_ byte: UInt8) -> Bool {
            guard cursor < data.endIndex, data[cursor] == byte else { return false }
            cursor += 1
            return true
        }
        func field() throws -> String {
            guard take(34) else { throw Failure.invalidCSV }
            var bytes: [UInt8] = []
            while cursor < data.endIndex {
                if take(34) {
                    if take(34) {
                        bytes.append(34)
                        continue
                    }
                    let value = String(decoding: bytes, as: UTF8.self)
                    guard value.utf8.elementsEqual(bytes) else { throw Failure.invalidCSV }
                    return value
                }
                guard data[cursor] != 0 else { throw Failure.invalidCSV }
                bytes.append(data[cursor])
                cursor += 1
            }
            throw Failure.invalidCSV
        }
        func record() throws -> [String] {
            var fields: [String] = []
            for index in columns.indices {
                if index > 0, !take(delimiter) { throw Failure.invalidCSV }
                fields.append(try field())
            }
            guard take(13), take(10) else { throw Failure.invalidCSV }
            return fields
        }
        guard try record() == columns else { throw Failure.invalidCSV }
        var result: [[String]] = []
        while cursor < data.endIndex { result.append(try record()) }
        return result
    }
}
#endif
