import Foundation
import Testing
@testable import filmfreaks

/// Reusable example for recommendation PRs. Independent of performance fixtures.
enum MovieTasteClubFixture {
    static let group = "kino-nord"
    static let strict = User(id: id(1), name: "Jan")
    static let generous = User(id: id(2), name: "Mira")
    static let frequent = User(id: id(3), name: "Lea")
    static let quiet = User(id: id(4), name: "Noa")
    static let members = [strict, generous, frequent, quiet]
    static let date = Date(timeIntervalSince1970: 1_700_000_000)

    static func id(_ value: UInt8) -> UUID {
        UUID(uuid: (0x72, 0x54, 0x4D, 0x43, 0, 0, 0x40, 0, 0x80, 0, 0, 0, 0, 0, 0, value))
    }

    static func row(
        _ key: UInt8, _ member: User?, _ fazit: Int?, scores: [RatingCriterion: Int] = [:],
        name: String? = nil, comment: String? = nil, updated: Date? = nil
    ) -> Rating {
        Rating(id: id(key), reviewerId: member?.id, reviewerName: name ?? member?.name ?? "",
               scores: scores, comment: comment, fazitScore: fazit, updatedAt: updated)
    }

    static func film(_ key: UInt8, _ rows: [Rating], genre: Int = 28) -> Movie {
        var movie = Movie(id: id(key), title: "Testfilm \(key)", year: "2025",
                          ratings: rows, watchedDate: date, tmdbId: Int(key), genreIds: [genre])
        movie.groupId = group
        return movie
    }

    static var history: [Movie] {
        var first = film(11, [
            row(51, strict, 6), row(52, generous, 8),
            row(53, frequent, 9, scores: [.action: 3, .humor: 1, .music: 3]),
            row(54, quiet, nil, comment: "Noch einmal ansehen")
        ])
        first.watchedDate = nil
        first.directors = [CastMember(personId: 41, name: "Ada")]
        first.cast = [CastMember(personId: 41, name: "Ada"), CastMember(personId: 42, name: "Ben")]
        first.keywordIds = [700, 701]
        return [
            first,
            film(12, [row(55, strict, 2), row(56, generous, nil, scores: [.humor: 3]),
                      row(57, frequent, 3)], genre: 18),
            film(13, [row(58, frequent, 7)]),
            film(14, [row(59, frequent, nil, scores: [.action: 1, .music: 2, .suspense: 0])], genre: 18),
            film(15, [row(60, frequent, 8)]),
            film(16, [row(61, frequent, 4)], genre: 18)
        ]
    }

    /// Jan and Mira have identical public seeds and opposing tastes.
    /// The two films without a public ID still shape the local ranking.
    static var personalHistory: [Movie] {
        let first = film(11, [row(71, strict, 9), row(72, generous, 9)], genre: 35)
        let second = film(12, [row(73, strict, 9), row(74, generous, 9)], genre: 35)
        let third = film(13, [row(75, frequent, 10)], genre: 35)
        var action = film(14, [row(76, strict, 10), row(77, generous, 1)], genre: 28)
        var drama = film(15, [row(78, strict, 1), row(79, generous, 10)], genre: 18)
        action.tmdbId = nil
        drama.tmdbId = nil
        return [first, second, third, action, drama]
    }

    static func input(
        _ watched: [Movie], users: [User] = members, backlog: [Movie] = [], groupID: String? = group
    ) throws -> MovieTasteInput {
        try source(watched, users: users, backlog: backlog, groupID: groupID).input()
    }

    static func source(
        _ watched: [Movie], users: [User] = members, backlog: [Movie] = [], groupID: String? = group
    ) throws -> MovieTasteSource {
        let context = MovieRatingWriteContext(groupId: groupID, activationID: id(6))
        let source = MovieTasteSource(
            scope: .init(context: context, memberActivationID: id(7)), memberGroupID: groupID,
            watched: watched, backlog: backlog, members: users
        )
        return try #require(source)
    }
}
