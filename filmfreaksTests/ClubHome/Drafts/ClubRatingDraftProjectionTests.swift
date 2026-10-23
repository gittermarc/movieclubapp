import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ClubRatingDraftProjectionTests {
    @Test func threeDraftPreviewOrdersByDateAndStableIDWithoutSatisfyingMissingContributions() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        let data = fixture.base.data
        var movies = (1...6).map { data.movie($0, title: "Film \($0)", watched: data.now) }
        movies[1].ratings = [Rating(reviewerId: data.member.id, reviewerName: data.member.name,
            scores: [:], comment: "Gespeicherter Textbeitrag")]
        try await fixture.prepare(movies: movies)
        let original = fixture.base.movies.movies
        for number in [4, 2, 3, 1] {
            try await fixture.stage(data.uuid(number), date: number == 4 ? data.now.addingTimeInterval(1) : data.now,
                baseline: movies[number - 1].ratings.first)
        }
        let result = fixture.presentation
        #expect(result.resumable.map(\.id) == [data.uuid(4), data.uuid(1), data.uuid(2), data.uuid(3)])
        #expect(result.preview.map(\.id) == [data.uuid(4), data.uuid(1), data.uuid(2)])
        #expect(result.showsAllDrafts)
        #expect(result.resumable.first { $0.id == data.uuid(2) }?.isSubmittedChange == true)
        #expect(result.missingPreview.map(\.id) == [data.uuid(5), data.uuid(6)])
        #expect(result.missingDraftCount == 3)
        #expect(fixture.home.missingRatingCount == 5)
        #expect(fixture.home.missingRatingMovieIDs.contains(data.uuid(1)))
        #expect(!fixture.home.missingRatingMovieIDs.contains(data.uuid(2)))
        #expect(fixture.base.movies.movies == original)
        #expect(fixture.base.movies.pendingRatingChangesCount == 0)
        #expect(fixture.base.ratingTransport.sent.isEmpty)
    }

    @Test func emptyCatalogAddsNoTasksAndMissingProfileNeverPublishesAnEmptySuccess() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        try await fixture.prepare()
        #expect(fixture.presentation.status == .loaded)
        #expect(fixture.presentation.rows.isEmpty)
        #expect(fixture.presentation.missingPreview.map(\.id) == fixture.home.missingRatingPreview.map(\.id))
        fixture.base.users.selectedUser = nil
        #expect(fixture.catalog.snapshot.status == .unavailable)
        #expect(fixture.presentation.status == .unavailable)
        #expect(fixture.presentation.rows.isEmpty)
        #expect(!fixture.home.context.hasPersonalContext)
    }

    @Test func partialCorruptFileKeepsReadableDraftsAndDoesNotEraseOrCountThemAsSubmitted() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        let data = fixture.base.data
        let badKey = fixture.key(data.uuid(2))
        let root = fixture.base.resources.rootURL.appendingPathComponent("drafts")
        let badURL = GroupScopedStorage.ratingDraftURL(root: root, key: badKey)
        let bytes = Data("broken-json".utf8)
        try AtomicRatingDraftFileAccess().writeDataAtomically(bytes, to: badURL)
        try await fixture.prepare(movies: [data.movie(1), data.movie(2), data.movie(3)])
        try await fixture.stage(data.uuid(1))
        let result = fixture.presentation
        #expect(result.status == .partial)
        #expect(result.resumable.map(\.id) == [data.uuid(1)])
        #expect(result.problems.map(\.id) == [data.uuid(2)])
        #expect(result.problems.first?.selection == nil)
        #expect(fixture.home.missingRatingCount == 3)
        #expect(result.missingPreview.map(\.id) == [data.uuid(2), data.uuid(3)])
        #expect(try Data(contentsOf: badURL) == bytes)
    }
}
