//
//  MovieSearchDiscoveryShelfView.swift
//  filmfreaks
//

internal import SwiftUI

struct MovieSearchDiscoveryShelfView<Card: View>: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    let shelf: MovieDiscoveryShelf
    let isLoading: Bool

    var scrollPositionID: Binding<Int?> = .constant(nil)

    let onRefresh: () -> Void
    @ViewBuilder let cardContent: (TMDbMovieResult) -> Card

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            MovieSearchDiscoverySectionHeaderView(shelf: shelf, onRefresh: onRefresh)

            if isLoading {
                MovieSearchRecommendationsSkeletonView()
            } else if shelf.results.isEmpty {
                if let error = shelf.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                        .padding(.bottom, 4)
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: displaySettings.metrics.rowHStackSpacing) {
                        ForEach(shelf.results) { result in
                            cardContent(result)
                        }
                    }
                    .scrollTargetLayout()
                    .padding(.horizontal)
                    .padding(.bottom, 2)
                }
                .scrollPosition(id: scrollPositionID, anchor: .leading)
                .accessibilityIdentifier("discover.shelf.\(shelf.kind.rawValue)")
            }

            if let lastUpdated = shelf.lastUpdated,
               !isLoading,
               !shelf.results.isEmpty {
                Text("Zuletzt aktualisiert: \(lastUpdated.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
                    .padding(.bottom, 2)
            }
        }
        .padding(.top, 2)
        .padding(.bottom, 4)
    }
}
