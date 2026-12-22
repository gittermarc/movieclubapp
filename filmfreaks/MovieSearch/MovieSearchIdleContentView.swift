internal import SwiftUI

struct MovieSearchIdleContentView: View {
    @MovieSearchTheme private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.layoutDirection) private var direction
    @ScaledMetric(relativeTo: .headline) private var titleMinimum: CGFloat = 110

    let viewState: MovieSearchViewState
    let recentQueries: [String]
    let discoveryRows: [MovieDiscoveryShelfState]
    let clubCards: MovieSearchClubCards?
    let canHide: Bool

    @Binding var scrollPositionID: String?
    let shelfScrollPosition: (MovieDiscoveryShelfKind) -> Binding<Int?>

    let membershipState: (TMDbMovieResult) -> MovieSearchMembershipState
    let onRecentQueryTap: (String) -> Void
    let onClearHistory: () -> Void
    let onRefreshDiscovery: (MovieDiscoveryShelfKind?) -> Void
    let onToggleMode: (MovieRecommendationMode) -> Void
    let onSelectPerspective: (MovieSearchClubCards, MovieRecommendationPerspective) -> Void
    let onCardAction: (MovieSearchDiscoveryItem, MovieSearchDiscoveryAction) -> Void

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(spacing: contentSpacing) {
                if viewState.showsRecentQueries {
                    MovieSearchRecentQueriesView(
                        recentQueries: recentQueries,
                        onTap: onRecentQueryTap,
                        onClearHistory: onClearHistory
                    )
                    .id("search.history")
                }

                if viewState.showsDiscovery {
                    discoveryContent
                }

                if viewState.primaryContent == .idlePlaceholder {
                    VStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.largeTitle)
                            .foregroundStyle(theme.metadata)
                        Text("Suche nach Filmtiteln auf TMDb")
                            .font(.subheadline)
                            .foregroundStyle(theme.metadata)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
                }
            }
            .scrollTargetLayout()
            .frame(maxWidth: .infinity, alignment: .top)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .scrollPosition(id: $scrollPositionID, anchor: .top)
        .accessibilityIdentifier("discover.scroll")
    }

    private let contentSpacing: CGFloat = 16
    private let shelfSpacing: CGFloat = 18

    @ViewBuilder
    private var discoveryContent: some View {
        // A single club card can span several screens at accessibility sizes.
        // Measure the heading and leading club shelf in the outer stack so
        // bringing the next shelf on screen cannot replace their height with
        // an estimate. Keep the remaining shelves lazy and in source order.
        let measureClub = dynamicTypeSize.isAccessibilitySize
            && discoveryRows.first?.kind == .personalizedRecommendations
        if measureClub, let club = discoveryRows.first {
            discoveryHeader.padding(.bottom, shelfSpacing - contentSpacing)
            discoveryShelf(club)
        }
        let remaining = discoveryRows.dropFirst(measureClub ? 1 : 0)
        if !measureClub || !remaining.isEmpty {
            LazyVStack(spacing: shelfSpacing) {
                if !measureClub { discoveryHeader }
                ForEach(remaining) { state in discoveryShelf(state) }
            }
            .scrollTargetLayout()
            .padding(.top, measureClub ? shelfSpacing - contentSpacing : 0)
        }
    }

    private var discoveryHeader: some View {
        MovieSearchAdaptiveRow(primaryMinimum: titleMinimum, spacing: 12,
            forceVertical: dynamicTypeSize.isAccessibilitySize, direction: direction) {
            Text("Entdecken")
                .foregroundStyle(theme.text)
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button { onRefreshDiscovery(nil) } label: {
                Label("Alle aktualisieren", systemImage: "arrow.clockwise")
                    .foregroundStyle(theme.action)
                    .font(.caption.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("discover.refresh.all")
        }
        .padding(.horizontal)
    }

    private func discoveryShelf(_ state: MovieDiscoveryShelfState) -> some View {
        MovieSearchDiscoveryShelfView(state: state,
            scrollPositionID: shelfScrollPosition(state.kind),
            onRefresh: { onRefreshDiscovery($0) },
            clubCards: state.kind == .personalizedRecommendations ? clubCards : nil,
            onToggleMode: onToggleMode, onSelectPerspective: onSelectPerspective,
            cardContent: discoveryCard)
    }

    private func discoveryCard(for item: MovieSearchDiscoveryItem) -> some View {
        let membership = membershipState(item.result)

        return MovieSearchDiscoveryCardView(
            result: item.result,
            isInWatched: membership.isInWatched,
            isInBacklog: membership.isInBacklog,
            onOpenDetail: { onCardAction(item, .detail) },
            onAddToWatched: { onCardAction(item, .watched) },
            onAddToBacklog: { onCardAction(item, .backlog) },
            explanation: item.explanation,
            onMoreLikeThis: item.club == nil ? nil : { onCardAction(item, .similar) },
            onHide: canHide && item.club != nil && item.result.id > 0 && !membership.isKnown
                ? { onCardAction(item, .hide) } : nil
        )
    }
}
