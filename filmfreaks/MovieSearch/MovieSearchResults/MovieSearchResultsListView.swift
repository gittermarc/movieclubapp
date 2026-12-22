//
//  MovieSearchResultsListView.swift
//  filmfreaks
//

internal import SwiftUI

struct MovieSearchResultsListView<Row: View>: View {

    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility
    @MovieSearchTheme private var theme

    let results: [TMDbMovieResult]
    let canLoadMore: Bool
    let isLoadingMore: Bool
    let pageError: String?
    let totalResults: Int
    @Binding var selectedSort: MovieSearchSortOption

    let keyboardHeight: CGFloat
    let keyboardAnimationDuration: Double

    @Binding var scrollPositionID: Int?

    let onLoadMore: () -> Void
    @ViewBuilder let rowContent: (TMDbMovieResult) -> Row

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                MovieSearchResultsToolbarView(selectedSort: $selectedSort,
                    resultsCount: results.count, totalResults: totalResults)
                ForEach(results) { result in
                    rowContent(result)
                        .onAppear {
                            // Infinite Scroll: wenn das letzte Element auftaucht -> laden
                            if results.last?.id == result.id, canLoadMore, pageError == nil {
                                onLoadMore()
                            }
                        }
                }

                footer
            }
            .scrollTargetLayout()
            .padding(.horizontal)
            .padding(.bottom, 8)
            .padding(.bottom, keyboardHeight)
            .animation(accessibility.reduceMotion ? nil : .easeOut(duration: keyboardAnimationDuration), value: keyboardHeight)
        }
        .scrollPosition(id: $scrollPositionID, anchor: .top)
        .accessibilityIdentifier("discover.results.scroll")
    }

    @ViewBuilder
    private var footer: some View {
        if isLoadingMore {
            HStack(spacing: 10) {
                MovieSearchLoadingIndicator(title: "Weitere Treffer werden geladen")
                    .accessibilityIdentifier("discover.search.paginationLoading")
                Text("Lade weitere Treffer…")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
            }
            .padding(.vertical, 14)
        } else if let pageError, canLoadMore {
            MovieSearchFailureView(message: pageError, retry: onLoadMore)
        } else if canLoadMore {
            Button(action: onLoadMore) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.down.circle")
                    Text("Mehr laden")
                }
                .font(.footnote.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .frame(minHeight: 44)
                .appearanceSoftLabel(displaySettings, standardFill: displaySettings.tintSoftBackground)
                .clipShape(RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius))
                .overlay {
                    if let palette = theme.palette {
                        RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius)
                            .strokeBorder(palette.controlOutline, lineWidth: accessibility.increasedContrast ? 2 : 1)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
            .padding(.bottom, 12)
        } else if totalResults > 0 {
            Text("Ende der Trefferliste.")
                .font(.caption)
                .foregroundStyle(theme.metadata)
                .padding(.vertical, 10)
        }
    }
}
