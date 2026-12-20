#if targetEnvironment(simulator)
import Foundation
@testable import filmfreaks

nonisolated extension CollectionExportCSVReader {
    static func text(_ cell: String) -> String? {
        guard !cell.isEmpty else { return nil }
        let marker = "TMC_TEXT|".utf8
        guard cell.utf8.starts(with: marker) else { return cell }
        // Drop bytes, not grapheme clusters. A combining mark can immediately follow the prefix.
        return String(decoding: cell.utf8.dropFirst(marker.count), as: UTF8.self)
    }

    static func number(_ cell: String) throws -> Int? {
        guard !cell.isEmpty else { return nil }
        guard let value = Int(cell), String(value) == cell else { throw Failure.invalidValue }
        return value
    }

    static func date(_ cell: String, day: Bool = false) throws -> String? {
        guard !cell.isEmpty else { return nil }
        let mask = day ? "yyyy-mm-dd" : "yyyy-mm-ddThh:mm:ss.fffZ"
        let matches = zip(cell.utf8, mask.utf8).allSatisfy { byte, token in
            token >= 97 ? (byte >= 48 && byte <= 57) : byte == token
        }
        guard cell.utf8.count == mask.utf8.count, matches else { throw Failure.invalidValue }
        return cell
    }

    static func names(_ cell: String) throws -> [String]? {
        guard !cell.isEmpty else { return nil }
        let json = try CollectionExportJSONTestParser.read(Data(cell.utf8), compact: true)
        guard let values = json as? [String] else { throw Failure.invalidValue }
        return values
    }

    static func scope(_ cells: [String]) throws -> CollectionExportSelection {
        func flag(_ index: Int) throws -> Bool {
            switch cells[index] {
            case "true": return true
            case "false": return false
            default: throw Failure.invalidValue
            }
        }
        guard let movies = CollectionExportMovies(rawValue: cells[3]),
              let ratings = CollectionExportRatings(rawValue: cells[4]) else { throw Failure.invalidValue }
        let value = try CollectionExportSelection(
            movies: movies, ratings: ratings, backlogRatings: flag(5), reviewerNames: flag(6),
            comments: flag(7), locations: flag(8)
        )
        guard ratings != .none || !(value.backlogRatings || value.reviewerNames || value.comments),
              movies != .watched || !value.backlogRatings,
              movies != .backlog || (!value.locations && (ratings == .none || value.backlogRatings))
        else { throw Failure.invalidValue }
        return value
    }
}
#endif
