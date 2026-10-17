internal import SwiftUI

/// The hero owns title, year and values; only the independent tagline follows it.
struct SearchResultDetailTitleSectionView: View {
    let taglineText: String?

    var body: some View {
        if let taglineText {
            Text("„\(taglineText)“")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .italic()
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("search.detail.tagline")
        }
    }
}
