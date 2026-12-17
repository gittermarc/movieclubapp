internal import SwiftUI

struct MovieSearchDiscoveryShelfView<Card: View>: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    let state: MovieDiscoveryShelfState
    var scrollPositionID: Binding<Int?> = .constant(nil)
    let onRefresh: (MovieDiscoveryShelfKind) -> Void
    let clubCards: MovieSearchClubCards?
    let onToggleMode: (MovieRecommendationMode) -> Void
    @ViewBuilder let cardContent: (MovieSearchDiscoveryItem) -> Card

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            MovieSearchDiscoverySectionHeaderView(state: state, onRefresh: onRefresh)
            if let clubCards, state.kind == .personalizedRecommendations {
                MovieSearchClubModeButton(state: state, mode: clubCards.mode, onToggle: onToggleMode)
            }
            if state.value?.shelf.results.isEmpty == false {
                // The same scroll host and stable movie IDs remain present
                // throughout refresh and recoverable cache-backed errors.
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: displaySettings.metrics.rowHStackSpacing) {
                        ForEach(state.shelf.results) { result in
                            cardContent(MovieSearchDiscoveryItem(result, row: state, club: clubCards))
                        }
                    }
                    .scrollTargetLayout()
                    .padding(.horizontal)
                    .padding(.bottom, 2)
                }
                .scrollPosition(id: scrollPositionID, anchor: .leading)
                .accessibilityIdentifier("discover.shelf.\(state.kind.rawValue)")
            } else if state.isBusy && state.value == nil {
                MovieSearchRecommendationsSkeletonView()
            } else if state.phase == .empty {
                Text(emptyMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            }
            if let error = state.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal)
                    .accessibilityIdentifier("discover.shelf.\(state.kind.rawValue).error")
            }
            if let shelf = state.value?.shelf, !shelf.isPartial, let lastUpdated = shelf.lastUpdated {
                Text("Zuletzt aktualisiert: \(lastUpdated.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            }
        }
        .padding(.top, 2)
        .padding(.bottom, 4)
        .id(state.id)
    }

    private var emptyMessage: String {
        switch state.kind {
        case .personalizedRecommendations: return "Noch keine passenden Empfehlungen für eure Sammlung."
        case .preferredProviders: return "Keine passenden Filme auf deinen ausgewählten Diensten."
        case .trending, .topRated, .nowPlaying, .popular: return "Gerade keine neuen Vorschläge in dieser Reihe."
        }
    }
}
