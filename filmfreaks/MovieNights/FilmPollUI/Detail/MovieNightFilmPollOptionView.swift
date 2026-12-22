internal import SwiftUI

/// A compact adaptive row; image loading uses the existing poster cache.
struct MovieNightFilmPollOptionView: View {
    @MovieNightTheme private var theme
    let count: MovieNightFilmPollCount
    let isFavorite: Bool
    let canEdit: Bool
    let onToggle: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 12) { poster; textContent }
                VStack(alignment: .leading, spacing: 10) { poster; textContent }
            }
            if let reason = MovieNightFilmPollComparison.availabilityReason(count.availability) {
                Label(reason, systemImage: "info.circle").font(.callout).foregroundStyle(theme.metadata)
            }
            if canEdit && (count.isSelectable || isFavorite) {
                Button(action: onToggle) {
                    Label(isFavorite ? "Favorit entfernen" : "Als Favorit wählen",
                        systemImage: isFavorite ? "checkmark.circle.fill" : "circle")
                        .frame(minHeight: 44)
                }
                .movieNightChoiceButton(isFavorite, standardTint: displaySettings.tintColor)
                .accessibilityLabel("\(MovieNightFilmPollComparison.movieLabel(count.option.movieRef)): \(isFavorite ? "Favorit entfernen" : "als Favorit wählen")")
                .accessibilityValue(isFavorite ? "Ausgewählt" : "Nicht ausgewählt")
                .accessibilityIdentifier("movieNight.filmPoll.favorite.\(count.option.id.uuidString)")
            } else if isFavorite {
                Label("Dein Favorit", systemImage: "checkmark.circle").font(.callout)
                    .foregroundStyle(theme.palette?.accent ?? .primary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(displaySettings.metrics.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .movieNightCardSurface()
    }

    private var poster: some View {
        GoalPosterTileView(posterURL: count.option.movieRef.posterURL,
            size: .init(width: typeSize.isAccessibilitySize ? 44 : 52, height: typeSize.isAccessibilitySize ? 66 : 78), cornerRadius: 8)
            .accessibilityHidden(true)
    }

    private var textContent: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(count.option.movieRef.title).font(.headline).fixedSize(horizontal: false, vertical: true)
            if !count.option.movieRef.year.isEmpty {
                Text(count.option.movieRef.year).font(.subheadline).foregroundStyle(theme.metadata)
            }
            Text("\(count.votes) \(count.votes == 1 ? "Stimme" : "Stimmen")")
                .font(.subheadline.bold())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
