internal import SwiftUI

/// Rating actions stay beside the navigation link so each control has its own hit target.
struct ContentMovieRatingAction: View {
    @EnvironmentObject private var userStore: UserStore
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 17
    static let targetSize: CGFloat = 44

    let movie: Movie
    let onRateMovie: (UUID) -> Void
    var surfacePalette: AppearancePalette? = nil

    private var title: String {
        ContentMovieRatingActionTitle.make(for: movie, selectedUser: userStore.selectedUser, members: userStore.users)
    }

    var body: some View {
        Button {
            onRateMovie(movie.id)
        } label: {
            Image(systemName: "star.bubble")
                .font(.system(size: min(iconSize, 28)))
                .frame(width: Self.targetSize, height: Self.targetSize)
                .contentShape(Rectangle())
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
