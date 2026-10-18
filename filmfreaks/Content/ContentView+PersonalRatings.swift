import Foundation

extension MovieLibraryView {
    var personalRatingContext: ContentPersonalRatingContext {
        ContentPersonalRatingContext(
            groupId: movieStore.currentGroupId,
            userGroupId: userStore.currentGroupId,
            selectedUser: userStore.selectedUser,
            members: userStore.users,
            writeContext: movieStore.ratingWriteContext
        )
    }

    /// Re-resolve a selected person's name after member updates. The explicit
    /// restriction remains visible until the user removes it.
    var currentPersonFilter: User? {
        guard let filterByUser else { return nil }
        return userStore.users.first(where: { $0.id == filterByUser.id }) ?? filterByUser
    }

    var personalSnapshotIsCurrent: Bool {
        movieItemsModel.isCurrent(
            personalContext: personalRatingContext, personalFilter: personalRatingFilter
        )
    }

    var watchedListEmptyState: ContentMovieItemsEmptyState? {
        personalSnapshotIsCurrent ? movieItemsModel.watchedEmptyState : .loading
    }

    var backlogListEmptyState: ContentMovieItemsEmptyState? {
        personalSnapshotIsCurrent ? movieItemsModel.backlogEmptyState : .loading
    }
}
