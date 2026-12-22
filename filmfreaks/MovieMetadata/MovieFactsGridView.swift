//
//  MovieFactsGridView.swift
//  filmfreaks
//

internal import SwiftUI

struct MovieFactsGridView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let presentation: MovieFactsPresentation

    private var columns: [GridItem] {
        [GridItem(dynamicTypeSize.isAccessibilitySize ? .flexible(minimum: 0) : .adaptive(minimum: 180), spacing: 10, alignment: .top)]
    }

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
            ForEach(presentation.items) { item in
                MovieFactCellView(item: item)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct MovieFactCellView: View {
    @MovieDetailTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings

    let item: MovieFactItem

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: item.systemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.palette?.accent ?? .secondary)

                Text(item.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(item.value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(theme.text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(MovieDetailSurface(inset: true, standard: displaySettings.tintSoftBackground, radius: 12))
    }
}
