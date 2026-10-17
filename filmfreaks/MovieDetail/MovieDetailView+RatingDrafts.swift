import Foundation

extension MovieDetailView {
    var ratingDraftContext: RatingDraftEditorContext? {
        RatingDraftContextResolver.context(
            groupId: movieStore.currentGroupId, userGroupId: userStore.currentGroupId,
            selectedUser: userStore.selectedUser, members: userStore.users,
            movieId: movie.id, writeContext: movieStore.ratingWriteContext
        )
    }

    func refreshRatingDraftStatus() async {
        await ratingDraftStatus.refresh(context: ratingDraftContext)
    }
}
