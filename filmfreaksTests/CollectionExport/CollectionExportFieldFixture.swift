#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Unique private sentinels in the source, explicit literals in the independent expectation.
@MainActor
enum CollectionExportFieldFixture {
    private typealias Club = YearInReviewHistory
    static let group = "PRIVATE-GROUP-072"
    static let member = User(id: Club.id(73), name: "PRIVATE-CURRENT-NAME", avatarVersion: "PRIVATE-AVATAR")
    static let full = CollectionExportOptions(
        movies: .both, ratings: .all, backlogDecision: .include,
        reviewerNames: true, comments: true, locations: true
    )

    static var watched: Movie {
        let row = Rating(
            id: Club.id(74), reviewerId: member.id, reviewerName: "  Rene\u{301}  ",
            scores: [.action: 0, .suspense: 1, .emotion: 2, .humor: 3, .music: -2, .ambition: 8, .erotic: 4],
            comment: "  „Cafe\u{301}“ ☕️\r\n\n\tZweite Zeile 🎞️  ", fazitScore: 15,
            updatedAt: Club.instant("2026-01-02T03:04:05Z").addingTimeInterval(0.875)
        )
        var movie = Movie(
            id: Club.id(75), title: "Licht, Ton", year: " 1998/99 ", tmdbRating: 98.765,
            ratings: [row], posterPath: "/PRIVATE-POSTER",
            watchedDate: Club.instant("2025-12-31T23:15:00Z").addingTimeInterval(0.375),
            watchedLocation: "  Saal 2  ", tmdbId: 27,
            genres: ["Thriller", "Drama", "Thriller"], genreIds: [850001, 850002],
            keywords: ["PRIVATE-KEYWORD"], keywordIds: [850003], suggestedBy: "PRIVATE-SUGGESTION",
            cast: [CastMember(personId: 850004, name: "Zoe"), CastMember(personId: -850005, name: "Ana")],
            directors: [CastMember(personId: 850006, name: "Yun"), CastMember(personId: 850007, name: "Ari")],
            addedAt: Club.instant("2024-02-29T15:00:00Z").addingTimeInterval(0.625),
            addedById: Club.id(76), addedByName: "PRIVATE-ADDED-BY"
        )
        movie.groupId = group
        movie.groupName = "PRIVATE-GROUP-NAME"
        return movie
    }

    static let backlog = Movie(
        id: Club.id(77), title: "Vormerkung", year: "", watchedDate: Club.instant("2026-07-14T22:30:00Z"),
        watchedLocation: "PRIVATE-BACKLOG-LOCATION", tmdbId: -850008, genres: [], cast: []
    )

    static func document(
        watched: [Movie], backlog: [Movie] = [], options: CollectionExportOptions,
        zoneID: String = "Europe/Berlin"
    ) async throws -> CollectionExportDocument {
        let zone = try #require(TimeZone(identifier: zoneID))
        let rig = try CollectionExportTestStores(groupID: group)
        defer { try? rig.resources.dispose() }
        await rig.groups.refresh()
        rig.publish(watched: watched, backlog: backlog, members: [member])
        rig.users.selectedUser = member
        let inventory = try await rig.capture().get().validated()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        calendar.locale = Locale(identifier: "de_DE")
        let time = CollectionExportTime(
            exportedAt: Club.now.addingTimeInterval(0.125), calendar: calendar,
            timeZone: zone, locale: Locale(identifier: "en_US_POSIX")
        )
        let result = try await CollectionExportProjector.project(inventory, options: options, time: time)
        return result.document
    }
}
#endif
