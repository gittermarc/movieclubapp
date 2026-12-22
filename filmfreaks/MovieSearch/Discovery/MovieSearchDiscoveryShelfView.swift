internal import SwiftUI

struct MovieSearchDiscoveryShelfView<Card: View>: View {
    @MovieSearchTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    let state: MovieDiscoveryShelfState
    var scrollPositionID: Binding<Int?> = .constant(nil)
    let onRefresh: (MovieDiscoveryShelfKind) -> Void
    let clubCards: MovieSearchClubCards?
    let onToggleMode: (MovieRecommendationMode) -> Void
    let onSelectPerspective: (MovieSearchClubCards, MovieRecommendationPerspective) -> Void
    @ViewBuilder let cardContent: (MovieSearchDiscoveryItem) -> Card

    private var personal: Bool {
        state.kind == .personalizedRecommendations && clubCards?.perspective == .personal
    }

    private var unavailable: Bool {
        (personal && clubCards?.personalIssue != nil) || clubCards?.awaitingFeedback == true
    }
    private var hasCards: Bool { !unavailable && state.value?.shelf.results.isEmpty == false }
    private var showsSkeleton: Bool { !unavailable && state.isBusy && state.value == nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            MovieSearchDiscoverySectionHeaderView(state: state, personal: personal,
                                                   unavailable: unavailable, onRefresh: onRefresh)
            if let clubCards, state.kind == .personalizedRecommendations {
                MovieSearchPerspectivePicker(cards: clubCards, onSelect: onSelectPerspective)
                MovieSearchClubModeButton(state: state, mode: clubCards.mode, onToggle: onToggleMode)
            }
            if state.kind == .personalizedRecommendations || hasCards {
                gallery
            } else if showsSkeleton {
                MovieSearchRecommendationsSkeletonView()
            }
            if !unavailable { messages }
        }
        .padding(.top, 2)
        .padding(.bottom, 4)
        .id(state.id)
    }

    /// Keep the first shelf mounted across audiences, loading and empty
    /// states. Neither placeholder IDs nor a transient nil can write an anchor.
    private var gallery: some View {
        let position: Binding<Int?> = hasCards ? scrollPositionID : .constant(nil)
        return ScrollView(.horizontal, showsIndicators: false) {
            if hasCards {
                HStack(alignment: .top, spacing: displaySettings.metrics.rowHStackSpacing) {
                    ForEach(state.shelf.results) { result in
                        cardContent(MovieSearchDiscoveryItem(result, row: state, club: clubCards))
                    }
                }
                .scrollTargetLayout()
                .padding(.horizontal)
                .padding(.bottom, 2)
            } else if showsSkeleton {
                MovieSearchRecommendationsSkeletonStrip()
            }
        }
        .scrollPosition(id: position, anchor: .leading)
        .accessibilityIdentifier("discover.shelf.\(state.kind.rawValue)")
        .accessibilityHidden(!hasCards)
        .allowsHitTesting(hasCards)
        .frame(height: hasCards || showsSkeleton ? nil : 0)
    }

    @ViewBuilder
    private var messages: some View {
        if !hasCards && state.phase == .empty {
            Text(emptyMessage)
                .font(.caption)
                .foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal)
        }
        if let error = state.errorMessage {
            Text(error)
                .font(.caption)
                .foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal)
                .accessibilityIdentifier("discover.shelf.\(state.kind.rawValue).error")
        }
        if let shelf = state.value?.shelf, !shelf.isPartial, let lastUpdated = shelf.lastUpdated {
            Text("Zuletzt aktualisiert: \(lastUpdated.formatted(date: .abbreviated, time: .shortened))")
                .font(.caption2)
                .foregroundStyle(theme.metadata)
                .padding(.horizontal)
        }
    }

    private var emptyMessage: String {
        switch state.kind {
        case .personalizedRecommendations:
            return personal ? "Zurzeit gibt es keine neuen Vorschläge für dich."
                            : "Noch keine passenden Empfehlungen für eure Sammlung."
        case .preferredProviders: return "Keine passenden Filme auf deinen ausgewählten Diensten."
        case .trending, .topRated, .nowPlaying, .popular: return "Gerade keine neuen Vorschläge in dieser Reihe."
        }
    }
}
