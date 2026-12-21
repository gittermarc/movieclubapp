#if DEBUG && targetEnvironment(simulator)
import Foundation

/// Independent values for the export session. Neither the review index nor the displayed
/// rating mode is a source for the two published arrays.
@MainActor
enum AppShellUITestExportData {
    static let now = instant("2026-09-30T12:00:00Z")
    static let a = User(id: id(1), name: "A")
    private static let b = User(id: id(2), name: "B")
    private static let c = User(id: id(3), name: "C")
    private static let former = User(id: id(6), name: "Ehemalig")
    static let members = [a, b, c]

    static func prepare(root: URL, persistence: PersistenceManager, groups: [String]) throws {
        let omitBacklog = AppShellUITestConfiguration.exportWithoutProfile
        let other = AppShellUITestFixture.groupB
        try AppShellUITestCollectionSeed.prepare(
            root: root, persistence: persistence, groups: groups,
            movies: { scoped($0 == other ? otherWatched : watched, to: $0) },
            backlog: { omitBacklog ? [] : scoped($0 == other ? otherBacklog : backlog, to: $0) },
            members: members
        )
    }

    private static func scoped(_ movies: [Movie], to group: String) -> [Movie] {
        movies.map { movie in
            var result = movie
            result.groupId = group
            return result
        }
    }

    private static func id(_ key: UInt8) -> UUID {
        UUID(uuid: (0x45, 0x58, 0x50, 0x54, 0, 0, 0x40, 0, 0x80, 0, 0, 0, 0, 0, 0, key))
    }

    private static func instant(_ timestamp: String) -> Date {
        ISO8601DateFormatter().date(from: timestamp)!
    }

    private static func row(
        _ key: UInt8, _ member: User, _ score: Int?,
        criteria: [RatingCriterion: Int] = [:], comment: String? = nil, updated: Date? = nil
    ) -> Rating {
        Rating(id: id(key), reviewerId: member.id, reviewerName: member.name, scores: criteria,
               comment: comment, fazitScore: score, updatedAt: updated)
    }

    private static func film(
        _ key: UInt8, _ title: String, _ date: Date?, _ rows: [Rating] = [], place: String? = nil
    ) -> Movie {
        Movie(id: id(key), title: title, year: "1998", ratings: rows,
              watchedDate: date, watchedLocation: place)
    }

    private static let watched = [
        film(11, "Brücke", instant("2026-01-17T12:00:00Z"), [
            row(51, a, 8), row(52, b, nil, criteria: [.action: 3, .music: 3]),
            row(53, c, nil, comment: "Nur Text")
        ], place: "Saal 1"),
        film(12, "Hafen", instant("2026-03-02T12:00:00Z"), [
            row(54, a, 6), row(55, b, 8), row(56, c, 10)
        ]),
        film(13, "Flut", instant("2026-03-09T12:00:00Z"), [
            row(57, a, 9), row(58, b, 9), row(59, c, 9)
        ]),
        film(14, "Nebel", instant("2026-03-20T12:00:00Z"), [
            row(60, a, 9, updated: instant("2026-03-20T20:00:00Z")),
            row(61, a, nil, comment: "Noch einmal sehen", updated: instant("2026-03-21T10:00:00Z"))
        ]),
        film(15, "Licht", instant("2026-08-03T12:00:00Z"), place: "@Kino"),
        film(16, "Ohne Datum", nil, [row(62, b, 4, updated: now)]),
        film(21, "Deich", instant("2025-02-01T12:00:00Z"), [row(63, a, 6), row(64, b, 8)]),
        film(22, "Sand", instant("2025-05-01T12:00:00Z"), [row(65, a, 7), row(66, b, 7)]),
        film(23, "Strand", instant("2025-09-30T23:59:59Z"), [row(67, a, 8), row(68, b, 6)]),
        film(24, "Eis", instant("2025-12-31T12:00:00Z"), [
            row(69, a, 5, updated: instant("2026-01-02T12:00:00Z"))
        ])
    ]

    private static let backlog = [
        film(31, "Matinee", nil),
        film(32, "Nachspiel", nil, [
            row(71, former, 7, comment: "Früher gesehen", updated: instant("2024-12-01T12:00:00Z"))
        ])
    ]

    // Same local IDs as in group A, different films and contributions.
    // A group change must invalidate the entire prepared file, including its scope.
    private static let otherWatched = [
        film(11, "Nordlicht", instant("2026-02-28T12:00:00Z"), [
            row(51, a, 2, comment: "Nur hier")
        ], place: "Kino B")
    ]

    private static let otherBacklog = [
        film(31, "Wolke", nil, [row(71, former, nil, comment: "Später")])
    ]
}
#endif
