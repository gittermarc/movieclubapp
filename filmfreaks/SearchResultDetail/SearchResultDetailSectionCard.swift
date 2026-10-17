//
//  SearchResultDetailSectionCard.swift
//  filmfreaks
//
//  Created by Marc Fechner on 17.01.26.
//

internal import SwiftUI

/// Card-Wrapper im Stil der Detail-Views.
/// Eigene Version, damit SearchResultDetailView unabhängig von anderen Refactors bleibt.
struct SearchResultDetailSectionCard<Content: View>: View {

    @EnvironmentObject private var displaySettings: DisplaySettings

    private let title: String?
    private let content: Content

    init(title: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title, !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(title)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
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
