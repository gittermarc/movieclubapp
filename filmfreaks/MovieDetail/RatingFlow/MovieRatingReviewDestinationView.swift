internal import SwiftUI

/// The destination shares the sheet's stack; editor save/status UI stays at root.
struct MovieRatingReviewDestinationView: View {
    @MovieDetailAccessibility private var accessibility
    @MovieDetailTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    @EnvironmentObject private var userStore: UserStore
    let movie: Movie
    let route: MovieRatingReviewRoute
    let reviewTransitionNamespace: Namespace.ID

    var body: some View {
        if let rating = MovieRatingReviewPresentation.rating(for: route, in: movie.ratings),
           let comment = MovieRatingReviewPresentation.comment(for: rating) {
            review(rating: rating, comment: comment)
        } else {
            ContentUnavailableView {
                Label("Rezension nicht verfügbar", systemImage: "quote.bubble")
                    .foregroundStyle(theme.text)
            } description: {
                Text("Die Bewertung wurde zwischenzeitlich geändert oder entfernt.")
                    .foregroundStyle(theme.metadata)
            }
            .background { theme.palette?.canvas.ignoresSafeArea() }
            .modifier(MovieDetailBar())
        }
    }

    @ViewBuilder
    private func review(rating: Rating, comment: String) -> some View {
        if accessibility.reduceMotion {
            reader(rating: rating, comment: comment)
        } else {
            reader(rating: rating, comment: comment)
                .navigationTransition(.zoom(sourceID: route.ratingID, in: reviewTransitionNamespace))
        }
    }

    private func reader(rating: Rating, comment: String) -> some View {
        MovieRatingReviewReaderView(
            movie: movie, rating: rating, comment: comment,
            member: MemberAvatarResolver.member(for: rating, in: userStore.users),
            groupId: userStore.currentGroupId,
            isCurrentUser: MovieRatingPresentation.belongsToCurrentUser(
                rating, selectedUserID: userStore.selectedUser?.id,
                selectedUserName: userStore.selectedUser?.name,
                ratings: movie.ratings, members: userStore.users
            ),
            tintColor: theme.palette?.accent ?? displaySettings.tintColor
        )
    }
}
