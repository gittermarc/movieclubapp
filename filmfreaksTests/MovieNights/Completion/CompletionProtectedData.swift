import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CompletionProtectedData {
    let drafts: RatingDraftStore
    let draft: RatingDraft
    let ratingJournal: RatingCloudDirtyJournal
    let ratingEntries: [RatingJournalEntry]
    let movieEntries: [MovieCloudDirtyJournalEntry]

    static func prepare(_ fixture: CompletionStoreFixture) async throws -> Self {
        let movie = try #require(fixture.movies.movies.first)
        let rating = try #require(movie.ratings.first)
        _ = try fixture.movies.movieDirtyJournal.recordChanges(saves: [(movie, false)],
            deleteIDs: [], groupId: fixture.event.groupId)
        let journal = RatingCloudDirtyJournal(rootURL: fixture.resources.rootURL)
        let mutation = try RatingMutationFactory.makeUpsert(rating: rating, movieId: movie.id,
            groupId: fixture.event.groupId, now: CompletionTestData.date)
        try journal.upsert(.init(mutation: mutation, attempts: 2, block: .retryLimit, lastError: "Kontrollierter bestehender Retry"))
        let key = RatingDraftKey(groupId: fixture.event.groupId, movieId: movie.id, reviewerId: fixture.member.id)
        let drafts = RatingDraftStore(rootURL: fixture.resources.rootURL)
        _ = try await drafts.load(key: key)
        let draft = RatingDraft(key: key, content: .init(comment: "Noch nicht abgegebener Entwurf"),
            updatedAt: CompletionTestData.date, baseline: rating)
        try drafts.stage(draft)
        try await drafts.flush()
        return .init(drafts: drafts, draft: draft, ratingJournal: journal,
            ratingEntries: try journal.entries(groupId: fixture.event.groupId),
            movieEntries: try fixture.movies.movieDirtyJournal.entriesStrict(groupId: fixture.event.groupId))
    }

    func verify(_ fixture: CompletionStoreFixture) async throws {
        #expect(try fixture.movies.movieDirtyJournal.entriesStrict(groupId: fixture.event.groupId) == movieEntries)
        #expect(try ratingJournal.entries(groupId: fixture.event.groupId) == ratingEntries)
        #expect(drafts.latestDraft(key: draft.key) == draft)
        let reopenedDrafts = RatingDraftStore(rootURL: fixture.resources.rootURL)
        let loaded = try await reopenedDrafts.load(key: draft.key)
        #expect(loaded == draft)
    }
}
