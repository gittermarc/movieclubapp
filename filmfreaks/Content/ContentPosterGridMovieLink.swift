internal import SwiftUI

/// The grid link owns navigation controls only; the rating presentation lives at Content's root.
struct ContentPosterGridMovieLink: View {
    @EnvironmentObject private var userStore: UserStore

    let movie: Movie
    @Binding var source: Movie
    let isBacklog: Bool
    let draftStore: RatingDraftStore?
    let onRateMovie: (UUID) -> Void
    let onDeleteMovie: () -> Void
    var ownRatingStatus: ContentOwnRatingStatus = .unavailable

    private var ratingActionTitle: String {
        ContentMovieRatingActionTitle.make(for: movie, selectedUser: userStore.selectedUser, members: userStore.users)
    }

    var body: some View {
        NavigationLink {
            MovieDetailView(movie: $source, isBacklog: isBacklog, draftStore: draftStore)
        } label: {
            ContentPosterGridCellView(movie: movie, ownRatingStatus: ownRatingStatus)
        }
        .buttonStyle(.plain)
        .accessibilityLabel([movie.title, ContentOwnRatingStatusView.title(for: ownRatingStatus)].compactMap { $0 }.joined(separator: ", "))
        .accessibilityIdentifier("rating.movie.grid.\(movie.id.uuidString)")
        .accessibilityAction(named: Text(ratingActionTitle)) {
            onRateMovie(movie.id)
        }
        .contextMenu {
            Button {
                onRateMovie(movie.id)
            } label: {
                Label(ratingActionTitle, systemImage: "star.bubble")
            }
            .accessibilityIdentifier("rating.movie.open.\(movie.id.uuidString)")

            Button(role: .destructive, action: onDeleteMovie) {
                Label("Löschen", systemImage: "trash")
            }
        }
    }
}
