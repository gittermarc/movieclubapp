internal import SwiftUI

struct MovieSearchIdleContentView: View {

    let viewState: MovieSearchViewState
    let recentQueries: [String]
    let discoveryShelves: [MovieDiscoveryShelf]
    let isLoadingDiscovery: Bool
    let discoveryError: String?

    @Binding var scrollPositionID: String?
    @Binding var shelfScrollPositionIDs: [String: Int]

    let membershipState: (TMDbMovieResult) -> MovieSearchMembershipState
    let onRecentQueryTap: (String) -> Void
    let onClearHistory: () -> Void
    let onRefreshDiscovery: () -> Void
    let onOpenDetail: (TMDbMovieResult) -> Void
    let onAddToWatched: (TMDbMovieResult) -> Void
    let onAddToBacklog: (TMDbMovieResult) -> Void

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(spacing: 16) {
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
                            .foregroundStyle(.secondary)
                        Text("Suche nach Filmtiteln auf TMDb")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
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

    @ViewBuilder
    private var discoveryContent: some View {
        let visibleShelves = discoveryShelves.filter { $0.hasVisibleContent }

        if isLoadingDiscovery && visibleShelves.isEmpty {
            MovieSearchDiscoveryShelfView(
                shelf: MovieDiscoveryShelf(
                    kind: .personalizedRecommendations,
                    subtitle: "Wir suchen gerade frische Inspirationen für euch.",
                    results: []
                ),
                isLoading: true,
                scrollPositionID: shelfScrollPosition(for: .personalizedRecommendations),
                onRefresh: onRefreshDiscovery,
                cardContent: discoveryCard
            )
        } else if visibleShelves.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(.tint)
                    Text("Inspiration")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Button(action: onRefreshDiscovery) {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption.weight(.semibold))
                            .padding(8)
                            .frame(minWidth: 44, minHeight: 44)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Vorschläge aktualisieren")
                }

                Text(discoveryError ?? "Noch keine Discovery-Vorschläge. Füge ein paar Filme mit TMDb-ID hinzu oder aktualisiere die Vorschläge.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)
            .padding(.top, 4)
        } else {
            LazyVStack(spacing: 18) {
                ForEach(visibleShelves) { shelf in
                    MovieSearchDiscoveryShelfView(
                        shelf: shelf,
                        isLoading: false,
                        scrollPositionID: shelfScrollPosition(for: shelf.kind),
                        onRefresh: onRefreshDiscovery,
                        cardContent: discoveryCard
                    )
                }
            }
            .scrollTargetLayout()
        }
    }

    private func shelfScrollPosition(for kind: MovieDiscoveryShelfKind) -> Binding<Int?> {
        Binding(
            get: { shelfScrollPositionIDs[kind.rawValue] },
            set: { shelfScrollPositionIDs[kind.rawValue] = $0 }
        )
    }

    private func discoveryCard(for result: TMDbMovieResult) -> some View {
        let membership = membershipState(result)

        return MovieSearchDiscoveryCardView(
            result: result,
            isInWatched: membership.isInWatched,
            isInBacklog: membership.isInBacklog,
            onOpenDetail: {
                onOpenDetail(result)
            },
            onAddToWatched: {
                onAddToWatched(result)
            },
            onAddToBacklog: {
                onAddToBacklog(result)
            }
        )
    }
}
