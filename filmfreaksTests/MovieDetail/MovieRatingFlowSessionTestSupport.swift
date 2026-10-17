import Foundation
@testable import filmfreaks

/// Reuses the isolated PR-3 store, transport, journal and clock. The new flow
/// receives that same draft store rather than touching the application's files.
@MainActor
extension MovieRatingIntegrationFixture {
    func makeFlowUsers(additionalMembers: [User] = []) -> UserStore {
        let selected = User(id: reviewerID, name: "Marc")
        let users = UserStore(testUsers: [selected] + additionalMembers, selectedUser: selected)
        users.currentGroupId = defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        return users
    }

    func makeFlowDraftStore() -> RatingDraftStore {
        RatingDraftStore(rootURL: rootURL, timing: clock, debounce: 600)
    }

    func makeFlowSession(
        movieStore: MovieStore, draftStore: RatingDraftStore,
        entry: MovieRatingFlowRequest.Entry = .ownRating
    ) -> MovieRatingFlowSession {
        MovieRatingFlowSession(
            request: MovieRatingFlowRequest(
                movieId: movie.id, writeContext: movieStore.ratingWriteContext, entry: entry
            ),
            draftStore: draftStore
        )
    }
}
