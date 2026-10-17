internal import SwiftUI

struct MovieMetadataAdditionalFactsSectionView: View {
    let releaseDateText: String?
    let originalTitleText: String?
    let originalLanguageText: String?
    let factsPresentation: MovieFactsPresentation?

    var body: some View {
        if let presentation = MovieMetadataAdditionalFactsPresentation.make(
            releaseDateText: releaseDateText,
            originalTitleText: originalTitleText,
            originalLanguageText: originalLanguageText,
            factsPresentation: factsPresentation
        ) {
            MovieDetailDisclosureSection(
                title: "Weitere Fakten", systemImage: "info.circle",
                accessibilityIdentifier: "movie.detail.disclosure.facts"
            ) {
                MovieFactsGridView(presentation: presentation)
            }
        }
    }
}
