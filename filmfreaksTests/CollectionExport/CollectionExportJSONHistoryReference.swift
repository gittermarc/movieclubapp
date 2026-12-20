#if targetEnvironment(simulator)
import Foundation
@testable import filmfreaks

/// Hand-counted v1 values. No source iteration, production key generation or date formatting.
enum CollectionExportJSONHistoryReference {
    static func watched(zoneID: String) -> CollectionExportDocument {
        let selection = CollectionExportSelection(
            movies: .watched, ratings: .all, backlogRatings: false,
            reviewerNames: true, comments: true, locations: true
        )
        return CollectionExportDocument(
            schemaVersion: 1, exportedAt: "2026-09-30T12:00:00.000Z",
            timeZone: zoneID, selection: selection, films: recent + earlier
        )
    }

    private static let recent: [CollectionExportFilm] = [
        film("F000001", "Brücke", "2026-01-17T12:00:00.000Z", "2026-01-17", ["Thriller"], [
            row("R000001", "P000001", "A", 8),
            row("R000002", "P000002", "B", nil, action: 3, music: 3),
            row("R000003", "P000003", "C", nil, comment: "Nur Text")
        ]),
        film("F000002", "Hafen", "2026-03-02T12:00:00.000Z", "2026-03-02", ["Thriller"], [
            row("R000004", "P000001", "A", 6),
            row("R000005", "P000002", "B", 8),
            row("R000006", "P000003", "C", 10)
        ]),
        film("F000003", "Flut", "2026-03-09T12:00:00.000Z", "2026-03-09", ["Drama"], [
            row("R000007", "P000001", "A", 9),
            row("R000008", "P000002", "B", 9),
            row("R000009", "P000003", "C", 9)
        ]),
        film("F000004", "Nebel", "2026-03-20T12:00:00.000Z", "2026-03-20", ["Thriller"], [
            row("R000010", "P000001", "A", 9, updated: "2026-03-20T20:00:00.000Z"),
            row("R000011", "P000001", "A", nil, updated: "2026-03-21T10:00:00.000Z",
                comment: "Noch einmal sehen")
        ]),
        film("F000005", "Licht", "2026-08-03T12:00:00.000Z", "2026-08-03", nil, [])
    ]

    private static let earlier: [CollectionExportFilm] = [
        film("F000006", "Ohne Datum", nil, nil, nil, [
            row("R000012", "P000002", "B", 4, updated: "2026-09-30T12:00:00.000Z")
        ]),
        film("F000007", "Deich", "2025-02-01T12:00:00.000Z", "2025-02-01", nil, [
            row("R000013", "P000001", "A", 6), row("R000014", "P000002", "B", 8)
        ]),
        film("F000008", "Sand", "2025-05-01T12:00:00.000Z", "2025-05-01", nil, [
            row("R000015", "P000001", "A", 7), row("R000016", "P000002", "B", 7)
        ]),
        film("F000009", "Strand", "2025-09-30T23:59:59.000Z", "2025-09-30", nil, [
            row("R000017", "P000001", "A", 8), row("R000018", "P000002", "B", 6)
        ]),
        film("F000010", "Eis", "2025-12-31T12:00:00.000Z", "2025-12-31", nil, [
            row("R000019", "P000001", "A", 5, updated: "2026-01-02T12:00:00.000Z")
        ])
    ]

    private static func film(
        _ key: String, _ title: String, _ date: String?, _ day: String?,
        _ genres: [String]?, _ rows: [CollectionExportRating]
    ) -> CollectionExportFilm {
        CollectionExportFilm(
            filmKey: key, list: .watched, title: title, year: "1998", tmdbId: nil,
            watchedDate: date, watchedDay: day, watchedLocation: nil, addedAt: nil,
            genres: genres, directors: nil, cast: nil, ratings: rows
        )
    }

    private static func row(
        _ key: String, _ profile: String, _ name: String, _ verdict: Int?,
        action: Int? = nil, music: Int? = nil, updated: String? = nil, comment: String? = nil
    ) -> CollectionExportRating {
        let scores = CollectionExportScores(
            action: action, suspense: nil, emotion: nil, humor: nil, music: music, ambition: nil, erotic: nil
        )
        return CollectionExportRating(
            ratingKey: key, profileKey: profile, reviewerName: name, updatedAt: updated,
            fazitScore: verdict, scores: scores, comment: comment
        )
    }
}
#endif
