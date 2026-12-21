#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Same display name, repeated contribution IDs, a name-only row and a migrated
/// profile with both matching and conflicting evidence. Both films have the same title.
struct CollectionExportReferencePeople {
    enum Audience { case club, firstJan, tessa }
    private typealias Club = YearInReviewHistory
    let first = User(id: Club.a.id, name: "Jan")
    let second = User(id: Club.b.id, name: "Jan")
    let migrated: User

    init() throws {
        // Fixed historical key for "review-club|tessa", independent of StableID.
        let id = try #require(UUID(uuidString: "C8F79A70-6A75-95D0-6030-64CF3E2995A9"))
        migrated = User(id: id, name: "Tessa")
    }

    var source: [Movie] {
        let rows = [
            Club.row(91, second, 5),
            Club.row(91, first, 0, criteria: [.action: 0], comment: ""),
            Club.row(91, first, nil, name: "TMC_TEXT|Jan", comment: "\u{FEFF}=1+2\r\n„Cafe\u{301}“ ☕️"),
            Club.row(91, nil, nil, name: "Jan", comment: "Unklar"),
            Club.row(91, migrated, nil, comment: "Erinnerung")
        ]
        let conflicting = Club.row(91, migrated, 6, name: "Alt")
        var film = Club.film(92, "A,B; \"C\"", nil, rows)
        film.watchedLocation = "@Saal\t3"
        return [film, Club.film(93, "A,B; \"C\"", nil, [conflicting])]
    }

    static func document(
        _ audience: Audience, grant: CollectionExportSelection, zoneID: String
    ) -> CollectionExportDocument {
        func row(
            _ key: String, _ profile: String?, _ name: String, _ score: Int?, _ comment: String?,
            action: Int? = nil
        ) -> CollectionExportRating {
            CollectionExportRating(
                ratingKey: key, profileKey: profile, reviewerName: grant.reviewerNames ? name : nil,
                updatedAt: nil, fazitScore: score, scores: CollectionExportScores(
                    action: action, suspense: nil, emotion: nil, humor: nil, music: nil, ambition: nil, erotic: nil
                ), comment: grant.comments ? comment : nil
            )
        }

        let first: [CollectionExportRating]
        let second: [CollectionExportRating]
        switch audience {
        case .club:
            first = [
                row("R000001", "P000001", "Jan", 5, nil),
                row("R000002", "P000002", "Jan", 0, "", action: 0),
                row("R000003", "P000002", "TMC_TEXT|Jan", nil, "\u{FEFF}=1+2\r\n„Cafe\u{301}“ ☕️"),
                row("R000004", nil, "Jan", nil, "Unklar"),
                row("R000005", "P000003", "Tessa", nil, "Erinnerung")
            ]
            second = [row("R000006", nil, "Alt", 6, nil)]
        case .firstJan:
            first = [
                row("R000001", "P000001", "Jan", 0, "", action: 0),
                row("R000002", "P000001", "TMC_TEXT|Jan", nil, "\u{FEFF}=1+2\r\n„Cafe\u{301}“ ☕️")
            ]
            second = []
        case .tessa:
            first = [row("R000001", "P000001", "Tessa", nil, "Erinnerung")]
            second = []
        }
        let location = grant.locations ? "@Saal\t3" : nil
        return CollectionExportDocument(
            schemaVersion: 1, exportedAt: "2026-09-30T12:00:00.000Z", timeZone: zoneID,
            selection: grant, films: [film("F000001", location, first), film("F000002", nil, second)]
        )
    }

    private static func film(
        _ key: String, _ location: String?, _ rows: [CollectionExportRating]
    ) -> CollectionExportFilm {
        CollectionExportFilm(
            filmKey: key, list: .watched, title: "A,B; \"C\"", year: "1998", tmdbId: nil,
            watchedDate: nil, watchedDay: nil, watchedLocation: location, addedAt: nil, genres: nil,
            directors: nil, cast: nil, ratings: rows
        )
    }
}
#endif
