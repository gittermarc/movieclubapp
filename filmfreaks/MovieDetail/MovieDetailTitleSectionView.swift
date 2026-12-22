internal import SwiftUI

/// Supplemental text below the hero. Title/year/ratings already belong to the hero.
struct MovieDetailTitleSectionView: View {
    @MovieDetailTheme private var theme
    let title: String
    let year: String
    let taglineText: String?
    let releaseDateText: String?
    let originalTitleText: String?
    let originalLanguageText: String?
    let tmdbRating: Double?

    var body: some View {
        if let taglineText, !taglineText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Text("„\(taglineText)“")
                .font(.subheadline)
                .italic()
                .foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
                .accessibilityIdentifier("movie.detail.tagline")
        }
    }
}
