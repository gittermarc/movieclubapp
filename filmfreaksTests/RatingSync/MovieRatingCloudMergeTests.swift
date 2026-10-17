import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingCloudMergeTests {
    private let groupId = "legacy-group"

    private func rating(_ id: UUID = UUID(), comment: String) -> Rating {
        Rating(reviewerId: id, reviewerName: "Marc", scores: [.action: 3], comment: comment)
    }

    @Test func fullSnapshotRemovesActuallyDeletedRemoteRatings() {
        let movie = Movie(title: "Test", year: "2026", ratings: [rating(comment: "Old")])
        let snapshot = MovieStoreCloudRatingSnapshot(ratingsByMovieId: [:], deletedKeys: [], isFullSnapshot: true)
        let merged = MovieRatingCloudMerge.applying(snapshot, to: [movie], localBaseline: [movie], groupId: groupId)
        let ratings = merged.first?.ratings ?? []
        #expect(ratings.isEmpty)
    }

    @Test func deltaPreservesUntouchedRatingsAndRemovesDeletedIdentity() {
        let removed = rating(comment: "Remove")
        let kept = rating(comment: "Keep")
        let movie = Movie(title: "Test", year: "2026", ratings: [removed, kept])
        let removedID = removed.reviewerId!
        let snapshot = MovieStoreCloudRatingSnapshot(
            ratingsByMovieId: [:], deletedKeys: [(movie.id, removedID.uuidString)], isFullSnapshot: false
        )
        let merged = MovieRatingCloudMerge.applying(snapshot, to: [movie], localBaseline: [movie], groupId: groupId)
        let ratings = merged.first?.ratings ?? []
        #expect(ratings == [kept])
    }

    @Test func deltaUpdatePreservesUnrelatedReviewers() {
        let reviewer = UUID()
        let old = rating(reviewer, comment: "Old")
        let other = rating(comment: "Other")
        let newer = rating(reviewer, comment: "New")
        let movie = Movie(title: "Test", year: "2026", ratings: [old, other])
        let snapshot = MovieStoreCloudRatingSnapshot(
            ratingsByMovieId: [movie.id: [newer]], deletedKeys: [], isFullSnapshot: false
        )
        let merged = MovieRatingCloudMerge.applying(snapshot, to: [movie], localBaseline: [movie], groupId: groupId)
        let ratings = merged.first?.ratings ?? []
        #expect(Set(ratings.map(\.comment)) == Set(["Other", "New"]))
    }

    @Test func pendingUpsertProtectsLocalValueFromAnOlderFullSnapshot() throws {
        let reviewer = UUID()
        let local = rating(reviewer, comment: "Local")
        let remote = rating(reviewer, comment: "Remote")
        let movie = Movie(title: "Test", year: "2026", ratings: [remote])
        let mutation = try RatingMutationFactory.makeUpsert(rating: local, movieId: movie.id, groupId: groupId, now: Date())
        let merged = MovieRatingCloudMerge.overlay(movies: [movie], mutations: [mutation], groupId: groupId)
        #expect(merged.first?.ratings.first?.comment == "Local")
    }

    @Test func pendingDeletePreventsAFullSnapshotFromResurrectingRating() {
        let reviewer = UUID()
        let movie = Movie(title: "Test", year: "2026", ratings: [rating(reviewer, comment: "Remote")])
        let deletion = RatingMutationFactory.makeDelete(movieId: movie.id, groupId: groupId, reviewerId: reviewer, now: Date())
        let merged = MovieRatingCloudMerge.overlay(movies: [movie], mutations: [deletion], groupId: groupId)
        let ratings = merged.first?.ratings ?? []
        #expect(ratings.isEmpty)
    }

    @Test func missingMoviesAreNeverInsertedByPendingRatings() throws {
        let local = rating(comment: "Local")
        let mutation = try RatingMutationFactory.makeUpsert(rating: local, movieId: UUID(), groupId: groupId, now: Date())
        let merged = MovieRatingCloudMerge.overlay(movies: [], mutations: [mutation], groupId: groupId)
        #expect(merged.isEmpty)
    }

    @Test func defaultContextLegacyIdentityMatchesPreparedMutation() throws {
        let legacy = Rating(reviewerName: " Marc ", scores: [:], comment: "Old")
        let movie = Movie(title: "Test", year: "2026", ratings: [legacy])
        var changed = legacy
        changed.comment = "New"
        let mutation = try RatingMutationFactory.makeUpsert(rating: changed, movieId: movie.id, groupId: nil, now: Date())
        let merged = MovieRatingCloudMerge.overlay(movies: [movie], mutations: [mutation], groupId: nil)
        #expect(merged.first?.ratings.count == 1)
        #expect(merged.first?.ratings.first?.comment == "New")
    }

    @Test func sameMovieAndReviewerInDifferentGroupsStayIndependent() throws {
        let local = rating(comment: "Other group")
        let movie = Movie(title: "Test", year: "2026")
        let mutation = try RatingMutationFactory.makeUpsert(rating: local, movieId: movie.id, groupId: "another-group", now: Date())
        let merged = MovieRatingCloudMerge.overlay(movies: [movie], mutations: [mutation], groupId: groupId)
        let ratings = merged.first?.ratings ?? []
        #expect(ratings.isEmpty)
    }
}
