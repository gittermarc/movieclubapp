#if targetEnvironment(simulator)
import Foundation
@testable import filmfreaks

/// Independent of the stores, the production projector and the key generator.
/// Extend the handwritten PR03 table with the PR01 backlog and A's exact positions.
enum CollectionExportReferenceHistory {
    private static let personalKeys = [
        "R000001": "R000001", "R000004": "R000002", "R000007": "R000003",
        "R000010": "R000004", "R000011": "R000005", "R000013": "R000006",
        "R000015": "R000007", "R000017": "R000008", "R000019": "R000009"
    ]

    static func document(_ grant: CollectionExportSelection, zoneID: String) -> CollectionExportDocument {
        var films: [CollectionExportFilm] = []
        if grant.movies != .backlog {
            let history = CollectionExportJSONHistoryReference.watched(zoneID: zoneID)
            for film in history.films {
                let rows = film.ratings.compactMap { watchedRow($0, grant: grant) }
                films.append(CollectionExportFilm(
                    filmKey: film.filmKey, list: .watched, title: film.title, year: "1998", tmdbId: nil,
                    watchedDate: film.watchedDate, watchedDay: film.watchedDay, watchedLocation: nil, addedAt: nil,
                    genres: film.genres, directors: nil, cast: nil, ratings: rows
                ))
            }
        }
        if grant.movies != .watched {
            let both = grant.movies == .both
            films.append(backlog(both ? "F000011" : "F000001", "Matinee", []))
            let include = grant.ratings == .all && grant.backlogRatings
            let rows = include ? [formerMember(both ? "R000020" : "R000001", grant: grant)] : []
            films.append(backlog(both ? "F000012" : "F000002", "Nachspiel", rows))
        }
        return CollectionExportDocument(
            schemaVersion: 1, exportedAt: "2026-09-30T12:00:00.000Z",
            timeZone: zoneID, selection: grant, films: films
        )
    }

    private static func watchedRow(
        _ row: CollectionExportRating, grant: CollectionExportSelection
    ) -> CollectionExportRating? {
        let key: String
        switch grant.ratings {
        case .none: return nil
        case .mine:
            guard let personal = personalKeys[row.ratingKey] else { return nil }
            key = personal
        case .all: key = row.ratingKey
        }
        return CollectionExportRating(
            ratingKey: key, profileKey: row.profileKey, reviewerName: grant.reviewerNames ? row.reviewerName : nil,
            updatedAt: row.updatedAt, fazitScore: row.fazitScore, scores: row.scores,
            comment: grant.comments ? row.comment : nil
        )
    }

    private static func formerMember(
        _ key: String, grant: CollectionExportSelection
    ) -> CollectionExportRating {
        CollectionExportRating(
            ratingKey: key, profileKey: nil, reviewerName: grant.reviewerNames ? "Ehemalig" : nil,
            updatedAt: "2024-12-01T12:00:00.000Z", fazitScore: 7,
            scores: CollectionExportScores(
                action: nil, suspense: nil, emotion: nil, humor: nil, music: nil, ambition: nil, erotic: nil
            ), comment: grant.comments ? "Früher gesehen" : nil
        )
    }

    private static func backlog(
        _ key: String, _ title: String, _ rows: [CollectionExportRating]
    ) -> CollectionExportFilm {
        CollectionExportFilm(
            filmKey: key, list: .backlog, title: title, year: "1998", tmdbId: nil, watchedDate: nil,
            watchedDay: nil, watchedLocation: nil, addedAt: nil, genres: nil, directors: nil, cast: nil,
            ratings: rows
        )
    }
}
#endif
