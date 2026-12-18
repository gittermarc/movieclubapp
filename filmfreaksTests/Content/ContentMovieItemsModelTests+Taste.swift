import Foundation
import Testing
@testable import filmfreaks

extension ContentMovieItemsModelTests {
    typealias Club = MovieTasteClubFixture

    func backlogIndex() -> MovieSearchIndexCache {
        MovieSearchIndexCache(locale: Locale(identifier: "de_DE"))
    }

    // Jan gives 9 and 1. His only action example has a deviation of +4,
    // shrunk to +1, divided by 9 and weighted by 1/2 for one contributor.
    var watchedExamples: [Movie] {
        var first = Club.film(11, [
            Club.row(51, Club.strict, 9, updated: Club.date),
            Club.row(52, Club.strict, nil, comment: "Text", updated: Club.date.addingTimeInterval(-1))
        ])
        first.keywordIds = [701]
        first.cast = [CastMember(personId: 40, name: "Ada")]
        return [first, Club.film(12, [Club.row(53, Club.strict, 1)], genre: 18)]
    }

    var backlogExamples: [Movie] {
        [Club.film(21, [], genre: 35), Club.film(22, [])]
    }

    func backlogInputs(watched: [Movie]? = nil, backlog: [Movie]? = nil,
                       members: [User] = [Club.strict, Club.generous],
                       activation: UInt8 = 7, enabled: Bool = true) -> ContentMovieItemsModel.Inputs {
        let context = MovieRatingWriteContext(groupId: Club.group, activationID: Club.id(6))
        let scope = MovieTasteScope(context: context, memberActivationID: Club.id(activation))
        let taste = ContentBacklogTaste(scope: scope, memberGroupID: Club.group, members: members)
        return .init(
            watchedMovies: watched ?? watchedExamples, backlogMovies: backlog ?? backlogExamples,
            watchedSearchText: "", backlogSearchText: "", filterByUser: nil, sort: .dateNewest,
            ratingDisplayMode: .ratingAverage, showTMDbRatingsInLists: false,
            personalContext: .init(groupId: Club.group, userGroupId: Club.group,
                                   selectedUser: nil, members: members, writeContext: context),
            backlogSort: .titleAZ, backlogTaste: enabled ? taste : nil
        )
    }

    nonisolated enum TasteEdit: CaseIterable, Equatable, Sendable {
        case genre, keyword, tmdbID, groupID, timestamp, cast, member, activation
    }

    @Test(arguments: TasteEdit.allCases)
    func equalCountsDoNotAuthorizeOldReasons(after edit: TasteEdit) async throws {
        var watched = watchedExamples
        var backlog = backlogExamples
        if edit == .keyword {
            backlog[1].genreIds = nil
            backlog[1].keywordIds = [701]
        }
        let original = backlogInputs(watched: watched, backlog: backlog)
        let model = ContentMovieItemsModel(searchIndex: backlogIndex())
        model.update(original)
        try await waitForUpdate(model)
        let previous = try #require(model.backlogItems(for: original).first)
        #expect(previous.id == Club.id(22))
        let match = try #require(previous.clubMatch)
        #expect(abs(match.score - 1.0 / 18.0) < 1e-12)
        #expect(match.reason != nil)
        var members = [Club.strict, Club.generous]
        var activation: UInt8 = 7
        switch edit {
        case .genre: backlog[1].genreIds = [18]
        case .keyword: backlog[1].keywordIds = [702]
        case .tmdbID: backlog[1].tmdbId = 221
        case .groupID: backlog[1].groupId = "kino-west"
        case .timestamp: watched[0].ratings[1].updatedAt = Club.date.addingTimeInterval(1)
        case .cast: backlog[0].cast = [CastMember(personId: 40, name: "Ada")]
        case .member: members[0] = Club.quiet
        case .activation: activation = 8
        }
        let next = backlogInputs(watched: watched, backlog: backlog, members: members, activation: activation)
        #expect(ContentMovieItemsInputSignature(inputs: original) != ContentMovieItemsInputSignature(inputs: next))
        #expect(model.backlogItems(for: next).isEmpty)
        let started = model.update(next)
        try #require(started)
        #expect(model.backlogItems(for: next).isEmpty)
        try await waitForUpdate(model)
        let result = model.backlogItems(for: next)
        try #require(result.count == 2)
        let repeated = model.update(next)
        #expect(!repeated)
        switch edit {
        case .tmdbID, .activation:
            #expect(result[0].id == Club.id(22))
            #expect(result[0].movie.tmdbId == (edit == .tmdbID ? 221 : 22))
            #expect(result[0].clubMatch == match)
        case .cast:
            #expect(result[0].id == Club.id(21))
            #expect(result[0].clubMatch?.score == match.score)
            #expect(result[0].clubMatch?.reason?.contains("Ada") == true)
        case .genre:
            #expect(result.map(\.id) == [Club.id(21), Club.id(22)])
            let negative = try #require(result[1].clubMatch)
            #expect(abs(negative.score + 1.0 / 18.0) < 1e-12)
            #expect(negative.reason == nil)
        case .keyword, .groupID, .timestamp, .member:
            #expect(result.map(\.id) == [Club.id(21), Club.id(22)])
            #expect(result.allSatisfy { $0.clubMatch == nil })
            #expect(!model.backlogHasEvidence)
        }
    }
}
