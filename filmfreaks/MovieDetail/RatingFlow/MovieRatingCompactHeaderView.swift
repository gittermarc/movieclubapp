internal import SwiftUI

struct MovieRatingCompactHeaderView: View {
    let movie: Movie

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            MovieRatingPosterThumbnailView(movie: movie, width: 42, height: 62, cornerRadius: 8)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(movie.title)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("rating.flow.movieTitle")
                Text(movie.year)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }
}
