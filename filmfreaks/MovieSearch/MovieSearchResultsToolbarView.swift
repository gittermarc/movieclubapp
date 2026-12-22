internal import SwiftUI

struct MovieSearchResultsToolbarView: View {
    @MovieSearchTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.layoutDirection) private var direction
    @MovieDetailAccessibility private var accessibility
    @ScaledMetric(relativeTo: .caption) private var countMinimum: CGFloat = 108
    @Binding var selectedSort: MovieSearchSortOption
    let resultsCount: Int
    let totalResults: Int

    var body: some View {
        MovieSearchAdaptiveRow(primaryMinimum: countMinimum, spacing: displaySettings.metrics.cardInnerSpacing,
            forceVertical: dynamicTypeSize.isAccessibilitySize, direction: direction) {
            Text("\(resultsCount) von \(totalResults) Treffer")
                .font(.caption)
                .foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("discover.search.count")
            sortMenu
        }
    }

    private var sortMenu: some View {
        Menu {
            ForEach(MovieSearchSortOption.allCases) { option in
                Button {
                    selectedSort = option
                } label: {
                    if selectedSort == option {
                        Label(option.rawValue, systemImage: "checkmark")
                    } else {
                        Text(option.rawValue)
                    }
                }
            }
        } label: {
            Label(selectedSort.rawValue, systemImage: "arrow.up.arrow.down")
                .font(.caption.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
                .frame(minHeight: 44)
                .searchControl(displaySettings, border: accessibility.increasedContrast ? .primary : nil)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Treffer sortieren")
        .accessibilityValue(selectedSort.rawValue)
        .accessibilityIdentifier("discover.search.sort")
    }
}
