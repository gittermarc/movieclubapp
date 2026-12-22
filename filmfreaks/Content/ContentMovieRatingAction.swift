internal import SwiftUI

/// Rating actions stay beside the navigation link so each control has its own hit target.
struct ContentMovieRatingAction: View {
    @EnvironmentObject private var userStore: UserStore

    let movie: Movie
    var compact: Bool = false
    let onRateMovie: (UUID) -> Void
    var surfacePalette: AppearancePalette? = nil

    private var title: String {
        ContentMovieRatingActionTitle.make(for: movie, selectedUser: userStore.selectedUser, members: userStore.users)
    }

    var body: some View {
        Button {
            onRateMovie(movie.id)
        } label: {
            if compact {
                Image(systemName: "star.bubble")
                    .frame(minWidth: 44, minHeight: 44)
            } else {
                Label(title, systemImage: "star.bubble")
                    .font(.caption.weight(.semibold))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minWidth: 44, minHeight: 44)
            }
        }
        .buttonStyle(.borderless)
        .foregroundStyle(surfacePalette.map { AnyShapeStyle($0.accent) } ?? AnyShapeStyle(.foreground))
        .accessibilityLabel("\(title): \(movie.title)")
        .accessibilityHint("Öffnet deine Bewertung direkt.")
        .accessibilityIdentifier("rating.movie.open.\(movie.id.uuidString)")
    }
}

struct ContentMovieRatingSwipeAction: View {
    @EnvironmentObject private var userStore: UserStore
    @Environment(\.self) private var environment
    var appearance = AppearancePaletteReader()

    let movie: Movie
    let onRateMovie: (UUID) -> Void
    var surfacePalette: AppearancePalette? = nil

    var body: some View {
        Button {
            onRateMovie(movie.id)
        } label: {
            Label(
                ContentMovieRatingActionTitle.make(for: movie, selectedUser: userStore.selectedUser, members: userStore.users),
                systemImage: "star.bubble"
            )
        }
        .tint((surfacePalette ?? appearance.current)?.swipeTint(in: environment) ?? .accentColor)
        .accessibilityIdentifier("rating.movie.swipe.\(movie.id.uuidString)")
    }
}

nonisolated enum ContentMovieRatingActionTitle {
    static func make(for movie: Movie, selectedUser: User?, members: [User]) -> String {
        OwnMovieRatingResolver.rating(in: movie.ratings, selectedUser: selectedUser, members: members) == nil
            ? "Jetzt bewerten"
            : "Bewertung bearbeiten"
    }
}
