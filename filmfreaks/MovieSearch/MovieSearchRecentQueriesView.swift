internal import SwiftUI

struct MovieSearchRecentQueriesView: View {
    @MovieSearchTheme private var theme
    let recentQueries: [String]
    let onTap: (String) -> Void
    let onClearHistory: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        HStack(spacing: displaySettings.metrics.cardInnerSpacing) {
            Image(systemName: "clock")
                .foregroundStyle(theme.metadata)
                .accessibilityHidden(true)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: displaySettings.metrics.cardInnerSpacing) {
                    ForEach(recentQueries, id: \.self) { term in
                        Button { onTap(term) } label: {
                            Text(term)
                                .font(.caption)
                                .lineLimit(1)
                                .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
                                .frame(minWidth: 44, minHeight: 44)
                                .searchControl(displaySettings)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Erneut suchen: \(term)")
                    }
                }
            }
            .accessibilityLabel("Zuletzt gesucht")
            if !recentQueries.isEmpty {
                Button(action: onClearHistory) {
                    Image(systemName: "trash")
                        .foregroundStyle(theme.palette?.accent ?? .secondary)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Suchverlauf löschen")
            }
        }
        .fontDesign(displaySettings.preferredFontDesign)
        .padding(.horizontal)
        .accessibilityElement(children: .contain)
    }
}
