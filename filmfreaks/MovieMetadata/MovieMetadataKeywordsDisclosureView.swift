internal import SwiftUI

struct MovieMetadataKeywordsDisclosureView: View {
    let keywordNames: [String]

    var body: some View {
        if !keywordNames.isEmpty {
            MovieDetailDisclosureSection(
                title: "Schlüsselwörter", systemImage: "tag",
                accessibilityIdentifier: "movie.detail.disclosure.keywords"
            ) {
                // The outer disclosure is the only expansion control for this section.
                Text(keywordNames.joined(separator: " · "))
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
