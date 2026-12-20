#if targetEnvironment(simulator)
import Foundation
@testable import filmfreaks

/// Hand-set PR02 values. The same text can enter five independently quoted columns.
enum CollectionExportCSVTextFixture {
    static func document(
        _ text: String = "Titel", genres: [String]? = nil,
        directors: [String]? = nil, cast: [String]? = nil,
        ratings: [CollectionExportRating]? = nil, showNames: Bool = true
    ) -> CollectionExportDocument {
        let selection = CollectionExportSelection(
            movies: .watched, ratings: .all, backlogRatings: false,
            reviewerNames: showNames, comments: true, locations: true
        )
        let scores = CollectionExportScores(
            action: 0, suspense: -2, emotion: nil, humor: 3, music: nil, ambition: nil, erotic: 1
        )
        let row = CollectionExportRating(
            ratingKey: "R000001", profileKey: "P000001", reviewerName: showNames ? text : nil,
            updatedAt: nil, fazitScore: -7, scores: scores, comment: text
        )
        let film = CollectionExportFilm(
            filmKey: "F000001", list: .watched, title: text, year: text, tmdbId: 7,
            watchedDate: nil, watchedDay: nil, watchedLocation: text, addedAt: nil,
            genres: genres, directors: directors, cast: cast, ratings: ratings ?? [row]
        )
        return CollectionExportDocument(
            schemaVersion: 1, exportedAt: "2026-09-30T12:00:00.000Z",
            timeZone: "Europe/Berlin", selection: selection, films: [film]
        )
    }

    static func unscored(_ key: String, comment: String?) -> CollectionExportRating {
        CollectionExportRating(
            ratingKey: key, profileKey: nil, reviewerName: nil, updatedAt: nil, fazitScore: nil,
            scores: CollectionExportScores(
                action: nil, suspense: nil, emotion: nil, humor: nil, music: nil, ambition: nil, erotic: nil
            ),
            comment: comment
        )
    }
}
#endif
