import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchClubRankingTests {
    private typealias Club = MovieTasteClubFixture

    @Test func pendingRatingChangesRankAndEvidenceWithoutAnotherSubscriptionOrFetch() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport, includePopular: true)
        defer { window.close() }
        await window.load()
        let first = try #require(window.row?.value)
        #expect(window.projections == 1)
        #expect(first.shelf.results.map(\.id) == [201, 202])
        let initial = try #require(window.ranked.first)
        let up = try #require(initial.score)
        // 9 and 3 give +3 above baseline. Source +1/12 and genre +1/80.
        #expect(abs(up - 263.0 / 240.0) < 1e-12)
        #expect(initial.testedSources.first?.signal?.positiveCount == 1)
        #expect(initial.testedMatches.first?.facts.map(\.feature) == [.genre(28)])
        #expect(initial.testedMatches.first?.signal.audienceCount == 2)

        try await window.save(1)
        await window.load()
        let second = try #require(window.row?.value)
        #expect(second.unfilteredResponse == first.unfilteredResponse)
        #expect(second.freshUntil == first.freshUntil)
        #expect(second.usableUntil == first.usableUntil)
        #expect(second.shelf.results.map(\.id) == [202, 201])
        #expect(second.shelf.results == window.ranked.map(\.result))
        let last = try #require(window.ranked.last)
        let down = try #require(last.score)
        // 1 and 3 give -1 below baseline. Source -1/36 and genre -1/240.
        #expect(abs(down - 697.0 / 720.0) < 1e-12)
        #expect(last.reasons != initial.reasons)
        #expect(last.testedSources.first?.signal?.negativeCount == 1)
        #expect(last.testedMatches.first?.signal.negativeCount == 1)
        #expect(window.projections == 2)

        // A later timestamp on the same winning rating changes no ranking input.
        try await window.save(1, comment: "Nur Text geändert")
        await window.load()
        #expect(window.row?.value == second)
        #expect(window.projections == 2)
        #expect(transport.plans == [[11, 12, 13]])
        #expect(transport.subscriptions.count == 2)
        #expect(transport.calls == [11, 12, 13])
        #expect(transport.popularCalls == 1)
        #expect(window.store.cloud.sent.isEmpty)
        #expect(window.store.loader.requestedGroups.isEmpty)
    }

    @Test func membershipAndGenreCorrectionsRebuildOnlyPersonalEvidence() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport)
        defer { window.close() }
        await window.load()
        #expect(window.ranked.first?.testedMatches.first?.facts.map(\.feature) == [.genre(28)])
        window.users.users = [Club.quiet]
        await window.load()
        #expect(window.users.selectedUser?.id == Club.quiet.id)
        #expect(window.ranked.map(\.score) == [1, 1])
        #expect(window.ranked.allSatisfy { $0.testedMatches.isEmpty })
        #expect(window.ranked.first?.testedSources.first?.signal == nil)
        window.users.users = [Club.strict, Club.quiet]
        await window.load()
        #expect(window.ranked.first?.testedSources.first?.signal?.positiveCount == 1)
        window.movies.movies[0].genreIds = [35]
        await window.load()
        let corrected = try #require(window.ranked.first)
        #expect(corrected.result.id == 201)
        #expect(corrected.testedMatches.isEmpty)
        let score = try #require(corrected.score)
        #expect(abs(score - 13.0 / 12.0) < 1e-12)
        #expect(window.projections == 4)
        #expect(transport.subscriptions == [.personalizedRecommendations])
        #expect(transport.calls == [11, 12, 13])
    }

    @Test func timestampChangesWhichOfTwoRatingsWinsWithoutChangingThePlan() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport)
        defer { window.close() }
        try #require(window.movies.movies.first?.id == Club.id(11))
        window.movies.movies[0].ratings = [
            Club.row(51, Club.strict, 9, updated: Club.date),
            Club.row(52, Club.strict, 1, updated: Club.date.addingTimeInterval(-1))
        ]
        await window.load()
        #expect(window.ranked.map(\.result.id) == [201, 202])
        try #require(window.movies.movies.first?.ratings.count == 2)
        window.movies.movies[0].ratings[1].updatedAt = Club.date.addingTimeInterval(1)
        await window.load()
        #expect(window.ranked.map(\.result.id) == [202, 201])
        #expect(window.ranked.last?.testedSources.first?.signal?.negativeCount == 1)
        #expect(window.projections == 2)
        #expect(transport.subscriptions == [.personalizedRecommendations])
        #expect(transport.calls == [11, 12, 13])
    }
}
