import Foundation
@testable import filmfreaks

/// Local UUIDs, fixed dates and the named members of the PR01 club.
/// Jan and Mira each rate the same two films 8 and 2. Neither of the
/// remaining members contributes a number. No TMDb score is needed.
enum ContentBacklogClubExample {
    typealias Club = MovieTasteClubFixture

    static let context = MovieRatingWriteContext(groupId: Club.group, activationID: Club.id(6))
    static let scope = MovieTasteScope(context: context, memberActivationID: Club.id(7))
    static let director = CastMember(personId: 41, name: "Ada")
    static let actor = CastMember(personId: 42, name: "Ben")

    static var history: [Movie] {
        var first = Club.film(11, [Club.row(51, Club.strict, 8), Club.row(52, Club.generous, 8)])
        first.directors = [director]
        first.cast = [actor]
        first.keywordIds = [701]
        first.watchedDate = nil
        let second = Club.film(12, [Club.row(53, Club.strict, 2), Club.row(54, Club.generous, 2)], genre: 18)
        return [first, second]
    }

    static func film(_ key: UInt8, _ title: String, genre: Int? = nil) -> Movie {
        var movie = Movie(id: Club.id(key), title: title, year: "2025",
                          genreIds: genre.map { [$0] }, suggestedBy: Club.quiet.name,
                          addedAt: Club.date.addingTimeInterval(Double(key)))
        movie.groupId = Club.group
        return movie
    }

    static func build(
        _ backlog: [Movie], watched: [Movie] = history,
        search: String = "", watchedSearch: String = "", proposer: User? = nil,
        selected: User? = nil, members: [User] = Club.members,
        memberGroupID: String? = Club.group, available: Bool = true,
        enabled: Bool = true, sort: MovieSortOption = .titleAZ,
        personalFilter: ContentPersonalRatingFilter = .all
    ) -> ContentMovieItemsSnapshot {
        let personal = ContentPersonalRatingContext(
            groupId: Club.group, userGroupId: memberGroupID, selectedUser: selected,
            members: members, writeContext: context
        )
        let taste = ContentBacklogTaste(scope: scope, memberGroupID: memberGroupID,
                                        members: members, isAvailable: available)
        let input = ContentMovieItemsSnapshotBuilder.Input(
            watchedMovies: watched, backlogMovies: backlog,
            watchedSearchText: watchedSearch, backlogSearchText: search,
            filterByUser: proposer, sort: .dateNewest, ratingDisplayMode: .ratingAverage,
            showTMDbRatingsInLists: false, personalContext: personal,
            personalFilter: personalFilter, backlogSort: sort, backlogTaste: enabled ? taste : nil
        )
        return ContentMovieItemsSnapshotBuilder.build(
            input: input, searchIndex: MovieSearchIndexCache(locale: Locale(identifier: "de_DE"))
        )
    }
}
