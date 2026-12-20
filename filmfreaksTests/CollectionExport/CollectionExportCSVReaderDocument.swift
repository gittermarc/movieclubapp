#if targetEnvironment(simulator)
import Foundation
@testable import filmfreaks

nonisolated extension CollectionExportCSVReader {
    /// A header on its own contains no selection, timestamp or zone. Use rows for that case.
    static func document(_ data: Data, delimiter: UInt8) throws -> CollectionExportDocument {
        let records = try rows(data, delimiter: delimiter)
        guard let first = records.first, first[0] == "1", let timestamp = try date(first[1]),
              let zone = text(first[2]), !zone.isEmpty else { throw Failure.invalidValue }
        let selection = try scope(first)
        var films: [CollectionExportFilm] = []
        var profiles = Set<String>()
        var nextRating = 1
        var index = 0
        while index < records.count {
            let start = records[index]
            guard start.prefix(9).elementsEqual(first.prefix(9)),
                  start[10] == key("F", films.count + 1),
                  let list = CollectionExportList(rawValue: start[11]),
                  list != .watched || films.last?.list != .backlog,
                  selection.movies == .both || selection.movies.rawValue == start[11]
            else { throw Failure.invalidRelationship }

            var ratings: [CollectionExportRating] = []
            if start[9] == "movie" {
                guard start.dropFirst(22).allSatisfy({ $0.isEmpty }) else { throw Failure.invalidRelationship }
                index += 1
            } else {
                guard start[9] == "rating", selection.ratings != .none,
                      list == .watched || selection.backlogRatings else { throw Failure.invalidRelationship }
                while index < records.count, records[index][10] == start[10] {
                    let row = records[index]
                    // Repeated fields must be byte-identical even for equivalent Unicode spellings.
                    guard (0..<22).allSatisfy({ row[$0].utf8.elementsEqual(start[$0].utf8) }),
                          row[22] == key("R", nextRating) else { throw Failure.invalidRelationship }
                    let rating = try contribution(row, selection)
                    if let profile = rating.profileKey, profiles.insert(profile).inserted {
                        guard profile == key("P", profiles.count) else { throw Failure.invalidRelationship }
                    }
                    ratings.append(rating)
                    nextRating += 1
                    index += 1
                }
            }
            films.append(try film(start, list: list, selection: selection, ratings: ratings))
        }
        return CollectionExportDocument(
            schemaVersion: 1, exportedAt: timestamp, timeZone: zone, selection: selection, films: films
        )
    }

    private static func key(_ prefix: String, _ ordinal: Int) -> String {
        let number = String(ordinal)
        return prefix + String(repeating: "0", count: max(0, 6 - number.count)) + number
    }

    private static func film(
        _ cells: [String], list: CollectionExportList, selection: CollectionExportSelection,
        ratings: [CollectionExportRating]
    ) throws -> CollectionExportFilm {
        let id = try number(cells[14])
        guard let title = text(cells[12]), let year = text(cells[13]), (id ?? 1) > 0,
              cells[15].isEmpty == cells[16].isEmpty,
              cells[17].isEmpty || (selection.locations && list == .watched)
        else { throw Failure.invalidValue }
        return try CollectionExportFilm(
            filmKey: cells[10], list: list, title: title, year: year, tmdbId: id,
            watchedDate: date(cells[15]), watchedDay: date(cells[16], day: true),
            watchedLocation: text(cells[17]), addedAt: date(cells[18]), genres: names(cells[19]),
            directors: names(cells[20]), cast: names(cells[21]), ratings: ratings
        )
    }

    private static func contribution(
        _ cells: [String], _ selection: CollectionExportSelection
    ) throws -> CollectionExportRating {
        guard cells[24].isEmpty || selection.reviewerNames, cells[34].isEmpty || selection.comments,
              selection.ratings != .mine || cells[23] == "P000001" else { throw Failure.invalidRelationship }
        let scores = try CollectionExportScores(
            action: number(cells[27]), suspense: number(cells[28]), emotion: number(cells[29]),
            humor: number(cells[30]), music: number(cells[31]), ambition: number(cells[32]), erotic: number(cells[33])
        )
        return try CollectionExportRating(
            ratingKey: cells[22], profileKey: cells[23].isEmpty ? nil : cells[23], reviewerName: text(cells[24]),
            updatedAt: date(cells[25]), fazitScore: number(cells[26]), scores: scores, comment: text(cells[34])
        )
    }
}
#endif
