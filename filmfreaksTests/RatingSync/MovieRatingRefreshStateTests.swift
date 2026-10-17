import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingRefreshStateTests {
    private func mutation(
        movieId: UUID, reviewerId: UUID, groupId: String? = "legacy-group",
        comment: String = "Local", deleting: Bool = false
    ) -> RatingCloudMutation {
        RatingCloudMutation(
            id: UUID(), key: RatingMutationKey(groupId: groupId, movieId: movieId, reviewerId: reviewerId),
            operation: deleting ? .delete : .upsert,
            rating: deleting ? nil : Rating(reviewerId: reviewerId, reviewerName: "Marc", scores: [.action: 3], comment: comment),
            createdAt: Date(timeIntervalSince1970: 100)
        )
    }

    @Test func acknowledgedUpsertStillProtectsAnOlderRefresh() {
        let movieId = UUID()
        let reviewerId = UUID()
        var state = MovieRatingRefreshState()
        let requestRevision = state.revision
        let edit = mutation(movieId: movieId, reviewerId: reviewerId)
        state.record(edit)
        state.recordServerRating(edit.rating, for: edit.key)
        let protected = state.protectedMutations(groupId: "legacy-group", startedAt: requestRevision, pending: [])
        #expect(protected.count == 1)
        #expect(protected.first?.rating?.comment == "Local")
    }

    @Test func acknowledgedDeleteStillProtectsAnOlderRefresh() {
        let movieId = UUID()
        let reviewerId = UUID()
        var state = MovieRatingRefreshState()
        let requestRevision = state.revision
        let deletion = mutation(movieId: movieId, reviewerId: reviewerId, deleting: true)
        state.record(deletion)
        state.recordServerRating(nil, for: deletion.key)
        let protected = state.protectedMutations(groupId: "legacy-group", startedAt: requestRevision, pending: [])
        #expect(protected.first?.operation == .delete)
    }

    @Test func newRequestCanAcceptAuthoritativeRemoteChanges() {
        let edit = mutation(movieId: UUID(), reviewerId: UUID())
        var state = MovieRatingRefreshState()
        state.record(edit)
        let protected = state.protectedMutations(groupId: "legacy-group", startedAt: state.revision, pending: [])
        #expect(protected.isEmpty)
    }

    @Test func pendingMutationWinsEvenWhenItPredatesTheRequest() {
        let edit = mutation(movieId: UUID(), reviewerId: UUID())
        var state = MovieRatingRefreshState()
        state.record(edit)
        let protected = state.protectedMutations(groupId: "legacy-group", startedAt: state.revision, pending: [edit])
        #expect(protected == [edit])
    }

    @Test func latestPendingIntentWinsOverAcknowledgedRevision() {
        let movieId = UUID()
        let reviewerId = UUID()
        let old = mutation(movieId: movieId, reviewerId: reviewerId, comment: "Old")
        let newer = mutation(movieId: movieId, reviewerId: reviewerId, comment: "New")
        var state = MovieRatingRefreshState()
        state.recordServerRating(old.rating, for: old.key)
        let protected = state.protectedMutations(groupId: "legacy-group", startedAt: 0, pending: [newer])
        #expect(protected == [newer])
    }

    @Test func groupsNeverShareProtectedIntentions() {
        let edit = mutation(movieId: UUID(), reviewerId: UUID(), groupId: "group-a")
        var state = MovieRatingRefreshState()
        state.record(edit)
        let protected = state.protectedMutations(groupId: "group-b", startedAt: 0, pending: [edit])
        #expect(protected.isEmpty)
    }

    @Test func nilAndBlankDefaultContextsAreEquivalent() {
        let edit = mutation(movieId: UUID(), reviewerId: UUID(), groupId: nil)
        var state = MovieRatingRefreshState()
        state.record(edit)
        let protected = state.protectedMutations(groupId: " ", startedAt: 0, pending: [])
        #expect(protected == [edit])
    }
}
