#if targetEnvironment(simulator)
import Foundation
@testable import filmfreaks

/// Hand-set wire values for one seen film and one backlog film with two different reviewers.
/// Does not call the production selection, key, time or ownership helpers.
enum CollectionExportJSONFieldMatrix {
    static func expected(
        _ movies: CollectionExportMovies, _ ratings: CollectionExportRatings,
        _ decision: CollectionExportBacklogDecision, _ mask: Int
    ) -> CollectionExportDocument? {
        let asks = movies != .watched && ratings != .none
        if asks && decision == .undecided { return nil }
        let effective: CollectionExportRatings = movies == .backlog && decision == .exclude ? .none : ratings
        let selection = CollectionExportSelection(
            movies: movies, ratings: effective, backlogRatings: asks && decision == .include,
            reviewerNames: effective != .none && mask & 1 != 0,
            comments: effective != .none && mask & 2 != 0, locations: movies != .backlog && mask & 4 != 0
        )
        var films: [CollectionExportFilm] = []
        if movies != .backlog { films.append(watched(selection)) }
        if movies != .watched { films.append(backlog(selection)) }
        return CollectionExportDocument(
            schemaVersion: 1, exportedAt: "2026-09-30T12:00:00.000Z",
            timeZone: "Europe/Berlin", selection: selection, films: films
        )
    }

    private static func watched(_ selection: CollectionExportSelection) -> CollectionExportFilm {
        let row = CollectionExportRating(
            ratingKey: "R000001", profileKey: "P000001",
            reviewerName: selection.reviewerNames ? "  Rene\u{301}  " : nil,
            updatedAt: "2026-01-02T03:04:05.875Z", fazitScore: 15,
            scores: CollectionExportScores(
                action: 0, suspense: 1, emotion: 2, humor: 3, music: -2, ambition: 8, erotic: 4
            ),
            comment: selection.comments ? "  „Cafe\u{301}“ ☕️\r\n\n\tZweite Zeile 🎞️  " : nil
        )
        return CollectionExportFilm(
            filmKey: "F000001", list: .watched, title: "Licht, Ton", year: " 1998/99 ", tmdbId: 27,
            watchedDate: "2025-12-31T23:15:00.375Z", watchedDay: "2026-01-01",
            watchedLocation: selection.locations ? "  Saal 2  " : nil, addedAt: "2024-02-29T15:00:00.625Z",
            genres: ["Thriller", "Drama", "Thriller"], directors: ["Yun", "Ari"], cast: ["Zoe", "Ana"],
            ratings: selection.ratings == .none ? [] : [row]
        )
    }

    private static func backlog(_ selection: CollectionExportSelection) -> CollectionExportFilm {
        let both = selection.movies == .both
        let absent = CollectionExportScores(
            action: nil, suspense: nil, emotion: nil, humor: nil, music: nil, ambition: nil, erotic: nil
        )
        var rows: [CollectionExportRating] = []
        if selection.backlogRatings {
            rows.append(CollectionExportRating(
                ratingKey: both ? "R000002" : "R000001", profileKey: "P000001",
                reviewerName: selection.reviewerNames ? "Früher" : nil,
                updatedAt: nil, fazitScore: 4, scores: absent, comment: selection.comments ? "Eigen" : nil
            ))
            if selection.ratings == .all {
                rows.append(CollectionExportRating(
                    ratingKey: both ? "R000003" : "R000002", profileKey: "P000002",
                    reviewerName: selection.reviewerNames ? "Gast" : nil,
                    updatedAt: nil, fazitScore: nil, scores: absent, comment: selection.comments ? "Fremd" : nil
                ))
            }
        }
        return CollectionExportFilm(
            filmKey: both ? "F000002" : "F000001", list: .backlog, title: "Vormerkung", year: "",
            tmdbId: nil, watchedDate: "2026-07-14T22:30:00.000Z", watchedDay: "2026-07-15",
            watchedLocation: nil, addedAt: nil, genres: [], directors: nil, cast: [], ratings: rows
        )
    }
}
#endif
