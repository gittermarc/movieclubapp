internal import SwiftUI

struct MovieNightCompletionMovieRow: View {
    @MovieNightTheme private var theme
    let movie: MovieNightMovieRef

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            GoalPosterTileView(posterURL: movie.posterURL, size: .init(width: 44, height: 66), cornerRadius: 10)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(movie.title).font(.body.weight(.semibold))
                Text(movie.year).font(.footnote).foregroundStyle(theme.metadata)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
