#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

extension CollectionExportOwnershipTests {
    /// Use both scopes on the same publication. The selected person must not
    /// affect the club's profile keys, and omitted rows must not consume keys.
    func project(
        _ rows: [[Rating]], members: [User], selected: User, group: String? = YearInReviewHistory.group
    ) async throws -> (all: [CollectionExportRating], mine: [CollectionExportRating], ambiguous: Bool) {
        let rig = try CollectionExportTestStores(groupID: group)
        defer { try? rig.resources.dispose() }
        if group != nil { await rig.groups.refresh() }
        let films = rows.enumerated().map { index, entries in
            var film = YearInReviewHistory.film(UInt8(90 + index), "Film", nil, entries)
            film.groupId = group
            return film
        }
        rig.publish(watched: films, members: members)
        rig.users.selectedUser = selected
        let inventory = try await rig.capture().get().validated()
        let zone = try #require(TimeZone(secondsFromGMT: 0))
        let time = CollectionExportTime(exportedAt: YearInReviewHistory.now, calendar: Calendar(identifier: .gregorian),
                                        timeZone: zone, locale: Locale(identifier: "en_US_POSIX"))
        let all = try await CollectionExportProjector.project(
            inventory, options: CollectionExportOptions(movies: .watched, ratings: .all,
                                                         reviewerNames: true, comments: true), time: time
        )
        let mine = try await CollectionExportProjector.project(
            inventory, options: CollectionExportOptions(movies: .watched, ratings: .mine,
                                                         reviewerNames: true, comments: true), time: time
        )
        let actual = all.document.films.map { $0.ratings.count }
        let expected = rows.map { $0.count }
        #expect(actual == expected)
        #expect(mine.document.films.count == rows.count)
        #expect(rig.movies.movies == films)
        return (all.document.films.flatMap(\.ratings), mine.document.films.flatMap(\.ratings),
                mine.review.hasAmbiguousOwnRatings)
    }
}
#endif
