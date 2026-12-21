#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension CollectionExportPersistenceFixture {
    func upsert(_ comment: String, score: Int?) async throws -> Rating {
        advanceClock()
        let row = Rating(reviewerId: f.member.id, reviewerName: f.member.name, scores: [:],
                         comment: comment, fazitScore: score, updatedAt: f.now)
        let result = await f.movies.upsertRating(for: key.movieId, rating: row,
                                                  context: f.movies.ratingWriteContext)
        let accepted = result == .savedPendingSync
        try #require(accepted, "Lokale Annahme")
        let mutation = try pending(.upsert)
        let matches = mutation.rating == row
        try #require(matches, "Ausstehender Beitrag")
        return row
    }

    func rejectDeletion() async throws {
        advanceClock()
        f.files.failWrite(PersistenceManager.Kind.watchedMovies.rawValue + ".json")
        defer { f.files.reset() }
        let result = await f.movies.deleteRating(for: key.movieId, reviewerId: key.reviewerId,
                                                  context: f.movies.ratingWriteContext)
        let refused: Bool
        if case .localFailure = result { refused = true } else { refused = false }
        let recorded = f.movies.ratingOperationErrors[f.movies.groupKey(f.group)] != nil
        try #require(refused && recorded, "Abgelehnte Löschung")
    }

    func delete() async throws -> RatingCloudMutation {
        advanceClock()
        let result = await f.movies.deleteRating(for: key.movieId, reviewerId: key.reviewerId,
                                                  context: f.movies.ratingWriteContext)
        let accepted = result == .savedPendingSync
        try #require(accepted, "Löschung mit ausstehendem Sync")
        return try pending(.delete)
    }

    private func advanceClock() {
        f.now = f.now.addingTimeInterval(60)
        source.ratingClock.now = f.now
    }

    func pending(_ operation: RatingMutationOperation) throws -> RatingCloudMutation {
        let queue = try #require(f.movies.ratingSyncCoordinator)
        let entries = try f.movies.ratingJournal.entries(groupId: f.group)
        let aligned = entries.count == 1 && entries == queue.pendingEntries(groupId: f.group)
        try #require(aligned, "Bewertungsjournal und Warteschlange")
        let mutation = try #require(entries.first?.mutation)
        let matches = mutation.operation == operation && mutation.key.movieId == key.movieId
            && mutation.key.reviewerId == key.reviewerId && mutation.key.groupId == f.group
        try #require(matches, "Ausstehende Operation")
        return mutation
    }

    func checkPending(_ expected: RatingCloudMutation) throws {
        let retained = try pending(expected.operation) == expected
        try #require(retained, "Erhalt der ausstehenden Operation")
    }

    /// The cache still contains the rating. Only the restored overlay hides it.
    func requireOldCache(_ row: Rating) throws {
        let url = GroupScopedStorage.groupJSONFileURL(root: f.resources.rootURL, groupId: f.group,
                                                       fileName: PersistenceManager.Kind.watchedMovies.rawValue + ".json")
        let cached = try JSONDecoder().decode([Movie].self, from: Data(contentsOf: url))
        let retained = cached.first { $0.id == key.movieId }?.ratings == [row]
        try #require(retained, "Alter Filmcache")
    }
}
#endif
