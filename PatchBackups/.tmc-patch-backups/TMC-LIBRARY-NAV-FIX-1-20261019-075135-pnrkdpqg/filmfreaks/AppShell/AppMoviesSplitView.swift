internal import SwiftUI

/// Both columns and the one detail host keep their identities when the window changes.
/// `moviesPath` remains the sole window-owned, activation-bound film selection.
@MainActor
struct AppMoviesSplitView<GlobalToolbar: ToolbarContent>: View {
    @EnvironmentObject private var movieStore: MovieStore
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.appRatingHandoff) private var ratingHandoff
    @ObservedObject var navigation: AppShellState
    @ScaledMetric(relativeTo: .body) private var collectionMinimumWidth: CGFloat = 300
    @ScaledMetric(relativeTo: .body) private var detailMinimumWidth: CGFloat = 520
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    @State private var ratingStatusRevision = UUID()

    let draftStore: RatingDraftStore?
    let onAction: (MovieLibraryAction) -> Void
    let onRefresh: () async -> Void
    let globalToolbar: GlobalToolbar

    var body: some View {
        GeometryReader { geometry in
            let showsColumns = AppShellLayoutPolicy.supportsMovieColumns(
                availableWidth: geometry.size.width,
                collectionMinimumWidth: collectionMinimumWidth,
                detailMinimumWidth: detailMinimumWidth,
                usesAccessibilityText: dynamicTypeSize.isAccessibilitySize
            )
            NavigationSplitView(columnVisibility: $columnVisibility,
                                preferredCompactColumn: compactColumn) {
                collection
                    .appShellContextInset(isEnabled: !showsColumns && navigation.movieSelection == nil)
                    .toolbar {
                        if !showsColumns, navigation.movieSelection == nil {
                            globalToolbar
                        }
                    }
                    .navigationSplitViewColumnWidth(
                        min: collectionMinimumWidth,
                        ideal: max(collectionMinimumWidth, geometry.size.width * 0.38),
                        max: max(collectionMinimumWidth, geometry.size.width * 0.48)
                    )
            } detail: {
                NavigationStack {
                    detail
                        .appShellContextInset(isEnabled: showsColumns || navigation.movieSelection != nil)
                        .navigationBarBackButtonHidden(!showsColumns)
                        .toolbar {
                            if showsColumns || navigation.movieSelection != nil {
                                globalToolbar
                            }
                            if !showsColumns, let selection = navigation.movieSelection {
                                ToolbarItem(placement: .topBarLeading) {
                                    Button("Filme", systemImage: "chevron.left") {
                                        returnToCollection(selection: selection)
                                    }
                                    .accessibilityIdentifier("shell.movies.back")
                                }
                            }
                        }
                }
            }
            .navigationSplitViewStyle(.balanced)
            // Scope the native split's compact presentation to the actual available space.
            // The surrounding native TabView retains the system's adaptive sidebar behavior.
            .environment(\.horizontalSizeClass, showsColumns ? .regular : .compact)
            .appMoviesLayoutTestStatus(showsColumns: showsColumns)
        }
        .onChange(of: navigation.presentation) { previous, next in
            if let previous, case .rating = previous, next == nil { ratingStatusRevision = UUID() }
        }
    }

    private var collection: some View {
        MovieLibraryView(
            draftStore: draftStore, onAction: onAction, onRefresh: onRefresh,
            onOpenMovie: { selection in
                guard selection.isCurrent(in: movieStore.ratingWriteContext) else { return }
                navigation.request(.movie(selection.movieID))
            }, navigationRequest: navigation.libraryNavigationRequest
        )
        .navigationTitle("Filme")
        .accessibilityIdentifier("shell.tab.movies")
    }

    @ViewBuilder
    private var detail: some View {
        if let selection = navigation.movieSelection {
            MovieLibraryDetailDestination(selection: selection, draftStore: draftStore,
                                          onRatingRequest: { navigation.request(.rating($0)) },
                                          ratingStatusRevision: ratingStatusRevision)
                // A different film gets its own local detail state; resizing keeps this ID.
                .id(selection)
        } else {
            ContentUnavailableView(
                "Film auswählen", systemImage: "film",
                description: Text("Wähle einen Film aus deiner Sammlung.")
            )
            .accessibilityIdentifier("shell.movies.emptySelection")
        }
    }

    private var compactColumn: Binding<NavigationSplitViewColumn> {
        Binding(
            get: { navigation.movieSelection == nil ? .sidebar : .detail },
            // This is presentation state, not a user's selection change. SwiftUI can
            // report sidebar while collapsing/expanding; only the explicit Back action
            // below has authority to clear a selected film.
            set: { _ in }
        )
    }

    private func returnToCollection(selection: AppMovieSelection) {
        let operation = {
            guard navigation.movieSelection == selection,
                  selection.isCurrent(in: movieStore.ratingWriteContext) else { return }
            navigation.moviesPath.removeAll()
        }
        if let ratingHandoff {
            ratingHandoff.request(operation)
        } else {
            operation()
        }
    }
}
