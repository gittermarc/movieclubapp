#if DEBUG && targetEnvironment(simulator)
import Foundation

/// Hand-counted v1 values for the fixed, isolated shell seed. No store, projector,
/// identity resolver, review value or share item is used to build the reference.
nonisolated enum AppShellUITestExportReference {
    private static let instant = "2026-09-30T12:00:00.000Z"
    private static let profiles = ["A": "P000001", "B": "P000002", "C": "P000003"]

    static func document(selection: CollectionExportSelection, otherGroup: Bool) -> CollectionExportDocument {
        var films: [CollectionExportFilm] = []
        var ratingIndex = 0

        func row(_ name: String, _ score: Int?, comment: String? = nil,
                 updated: String? = nil, criteria: Int? = nil) -> CollectionExportRating? {
            guard selection.ratings == .all || (selection.ratings == .mine && name == "A") else { return nil }
            ratingIndex += 1
            let key = (ratingIndex < 10 ? "R00000" : "R0000") + String(ratingIndex)
            let values = CollectionExportScores(action: criteria, suspense: nil, emotion: nil, humor: nil,
                                                music: criteria, ambition: nil, erotic: nil)
            return CollectionExportRating(
                ratingKey: key, profileKey: profiles[name], reviewerName: selection.reviewerNames ? name : nil,
                updatedAt: updated,
                fazitScore: score, scores: values, comment: selection.comments ? comment : nil
            )
        }

        func film(_ key: String, _ title: String, _ day: String?, _ rows: [CollectionExportRating?] = [],
                  place: String? = nil, list: CollectionExportList = .watched, time: String = "12:00:00") {
            films.append(CollectionExportFilm(
                filmKey: key, list: list, title: title, year: "1998", tmdbId: nil,
                watchedDate: day.map { "\($0)T\(time).000Z" }, watchedDay: day,
                watchedLocation: selection.locations ? place : nil,
                addedAt: nil, genres: nil, directors: nil, cast: nil, ratings: rows.compactMap { $0 }
            ))
        }

        func result() -> CollectionExportDocument {
            CollectionExportDocument(schemaVersion: 1, exportedAt: instant, timeZone: TimeZone.gmt.identifier,
                                     selection: selection, films: films)
        }

        if otherGroup {
            film("F000001", "Nordlicht", "2026-02-28", [row("A", 2, comment: "Nur hier")], place: "Kino B")
            film("F000002", "Wolke", nil, [row("Ehemalig", nil, comment: "Später")], list: .backlog)
            return result()
        }

        film("F000001", "Brücke", "2026-01-17", [
            row("A", 8), row("B", nil, criteria: 3), row("C", nil, comment: "Nur Text")
        ], place: "Saal 1")
        film("F000002", "Hafen", "2026-03-02", [row("A", 6), row("B", 8), row("C", 10)])
        film("F000003", "Flut", "2026-03-09", [row("A", 9), row("B", 9), row("C", 9)])
        film("F000004", "Nebel", "2026-03-20", [
            row("A", 9, updated: "2026-03-20T20:00:00.000Z"),
            row("A", nil, comment: "Noch einmal sehen", updated: "2026-03-21T10:00:00.000Z")
        ])
        film("F000005", "Licht", "2026-08-03", place: "@Kino")
        film("F000006", "Ohne Datum", nil, [row("B", 4, updated: instant)])
        film("F000007", "Deich", "2025-02-01", [row("A", 6), row("B", 8)])
        film("F000008", "Sand", "2025-05-01", [row("A", 7), row("B", 7)])
        film("F000009", "Strand", "2025-09-30", [row("A", 8), row("B", 6)], time: "23:59:59")
        film("F000010", "Eis", "2025-12-31", [row("A", 5, updated: "2026-01-02T12:00:00.000Z")])
        if selection.movies == .both {
            film("F000011", "Matinee", nil, list: .backlog)
            film("F000012", "Nachspiel", nil, [
                selection.backlogRatings
                    ? row("Ehemalig", 7, comment: "Früher gesehen", updated: "2024-12-01T12:00:00.000Z") : nil
            ], list: .backlog)
        }
        return result()
    }
}
#endif
