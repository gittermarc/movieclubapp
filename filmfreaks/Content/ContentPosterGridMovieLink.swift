internal import SwiftUI

/// The grid link owns navigation controls only; the rating presentation lives at Content's root.
struct ContentPosterGridMovieLink: View {
    @EnvironmentObject private var userStore: UserStore
    @EnvironmentObject private var displaySettings: DisplaySettings

    let movie: Movie
    @Binding var source: Movie
    let isBacklog: Bool
    let draftStore: RatingDraftStore?
    let onRateMovie: (UUID) -> Void
    let onDeleteMovie: () -> Void
    var ownRatingStatus: ContentOwnRatingStatus = .unavailable
    var onOpenMovie: ((UUID) -> Void)? = nil
    var clubReason: String? = nil

    private var ratingActionTitle: String {
        ContentMovieRatingActionTitle.make(for: movie, selectedUser: userStore.selectedUser, members: userStore.users)
    }

    private var accessibilityTitle: String {
        let value = ContentRatingValuePresentation.make(
            movie: movie,
            ratingDisplayMode: displaySettings.ratingDisplayMode,
            showRatings: displaySettings.showRatings,
            showTMDbRatingsInLists: displaySettings.showTMDbRatingsInLists
        )
        return [
            movie.title,
            movie.year.isEmpty ? nil : movie.year,
            ContentOwnRatingStatusView.title(for: ownRatingStatus),
            value?.accessibilityLabel
        ].compactMap { $0 }.joined(separator: ", ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardVerticalSpacing) {
            movieLink
            if isBacklog, let clubReason {
                ContentBacklogReasonView(
                    movieID: movie.id, title: movie.title, reason: clubReason, compact: true
                )
            }
        }
    }

    private var movieLink: some View {
        Group {
            if let onOpenMovie {
                Button {
                    onOpenMovie(movie.id)
                } label: {
                    ContentPosterGridCellView(movie: movie, ownRatingStatus: ownRatingStatus)
                }
            } else {
                NavigationLink {
                    MovieDetailView(movie: $source, isBacklog: isBacklog, draftStore: draftStore)
                } label: {
                    ContentPosterGridCellView(movie: movie, ownRatingStatus: ownRatingStatus)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityTitle)
        .accessibilityHint(ownRatingStatus == .ambiguous
            ? "Film öffnen. Ältere Beiträge können diesem Mitglied nicht eindeutig zugeordnet werden."
            : "Film öffnen")
        .accessibilityIdentifier("rating.movie.grid.\(movie.id.uuidString)")
        .recommendationFootprint(.movieLink)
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
