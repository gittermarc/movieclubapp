internal import SwiftUI

struct MovieSearchIdleContentView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.layoutDirection) private var direction
    @ScaledMetric(relativeTo: .headline) private var titleMinimum: CGFloat = 110

    let viewState: MovieSearchViewState
    let recentQueries: [String]
    let discoveryRows: [MovieDiscoveryShelfState]

    @Binding var scrollPositionID: String?
    @Binding var shelfScrollPositionIDs: [String: Int]

    let membershipState: (TMDbMovieResult) -> MovieSearchMembershipState
    let onRecentQueryTap: (String) -> Void
    let onClearHistory: () -> Void
    let onRefreshDiscovery: (MovieDiscoveryShelfKind?) -> Void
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

    private var discoveryContent: some View {
        LazyVStack(spacing: 18) {
            MovieSearchAdaptiveRow(primaryMinimum: titleMinimum, spacing: 12,
                forceVertical: dynamicTypeSize.isAccessibilitySize, direction: direction) {
                Text("Entdecken")
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button { onRefreshDiscovery(nil) } label: {
                    Label("Alle aktualisieren", systemImage: "arrow.clockwise")
                        .font(.caption.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("discover.refresh.all")
            }
            .padding(.horizontal)
            ForEach(discoveryRows) { state in
                MovieSearchDiscoveryShelfView(state: state,
                    scrollPositionID: shelfScrollPosition(for: state.kind),
                    onRefresh: { onRefreshDiscovery($0) }, cardContent: discoveryCard)
            }
        }
        .scrollTargetLayout()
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
