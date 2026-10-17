//
//  MovieDetailSectionCard.swift
//  filmfreaks
//
//  Extracted from MovieDetailView.swift to keep the main view small and readable.
//

internal import SwiftUI

/// Einheitliches Card-Layout fuer `MovieDetailView`.
struct MovieDetailSectionCard<Content: View>: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    private let title: String?
    private let content: Content

    init(title: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            if let title {
                Text(title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
            }
            content
        }
        .padding(displaySettings.metrics.cardPadding + 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
                .fill(Color(.secondarySystemBackground))
        )
        .fontDesign(displaySettings.preferredFontDesign)
    }
}
