internal import SwiftUI

/// Both columns and the one detail host keep their identities when the window changes.
/// `moviesPath` remains the sole window-owned, activation-bound film selection.
@MainActor
struct AppMoviesSplitView<GlobalToolbar: ToolbarContent>: View {
    @EnvironmentObject private var movieStore: MovieStore
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.appRatingHandoff) private var ratingHandoff
    var reader = AppearancePaletteReader()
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
        let context = movieStore.ratingWriteContext
        let column = navigation.movieSplitColumnBinding(context: context)
        return GeometryReader { geometry in
            let showsColumns = AppShellLayoutPolicy.supportsMovieColumns(
                availableWidth: geometry.size.width,
                collectionMinimumWidth: collectionMinimumWidth,
                detailMinimumWidth: detailMinimumWidth,
                usesAccessibilityText: dynamicTypeSize.isAccessibilitySize
            )
            let destination = navigation.movieSplitDestinationBinding(context: context, showsColumns: showsColumns)
            let hasDestination = destination.wrappedValue != nil
            NavigationSplitView(columnVisibility: $columnVisibility,
                                preferredCompactColumn: column) {
                collection
                    .environment(\.libraryDetailID, showsColumns ? destination.wrappedValue?.movieID : nil)
                    .appShellContextInset(isEnabled: !showsColumns && !hasDestination)
                    .toolbar {
                        if !showsColumns, !hasDestination {
                            globalToolbar
                        }
                    }
                    .navigationSplitViewColumnWidth(
                        min: collectionMinimumWidth,
                        ideal: max(collectionMinimumWidth, geometry.size.width * 0.38),
                        max: max(collectionMinimumWidth, geometry.size.width * 0.48)
                    )
                    // Register once outside all three lazy library layouts.
                    // The same item replaces the wide placeholder or opens
                    // the compact destination in an already visible Films tab.
                    .navigationDestination(item: destination) { selection in
                        movieDetail(selection, showsColumns: showsColumns)
                    }
            } detail: {
                let surface = reader.current?.shellSurface
                ContentUnavailableView(
                    "Film auswählen", systemImage: "film",
                    description: Text("Wähle einen Film aus deiner Sammlung.")
                )
                .foregroundStyle(surface.map { AnyShapeStyle($0.text) } ?? AnyShapeStyle(.foreground))
                .background(surface?.canvas ?? Color.clear)
                .accessibilityIdentifier("shell.movies.emptySelection")
                .appShellContextInset(isEnabled: showsColumns && !hasDestination)
                .toolbar {
                    if showsColumns, !hasDestination { globalToolbar }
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
    }

    private func movieDetail(_ selection: AppMovieSelection, showsColumns: Bool) -> some View {
        MovieLibraryDetailDestination(selection: selection, draftStore: draftStore,
                                      onRatingRequest: { navigation.request(.rating($0)) },
                                      ratingStatusRevision: ratingStatusRevision)
            .id(selection)
            .appShellContextInset()
            .navigationBarBackButtonHidden(!showsColumns)
            .toolbar {
                if !showsColumns {
                    ToolbarItem(id: "shell.movies.back", placement: .topBarLeading) {
                        Button {
                            returnToCollection(selection: selection)
                        } label: {
                            AppShellToolbarIcon(name: "chevron.backward")
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Filme")
                        .accessibilityIdentifier("shell.movies.back")
                    }
                }
                globalToolbar
            }
    }

    private func returnToCollection(selection: AppMovieSelection) {
        let revision = navigation.movieNavigationRevision
        let operation: @MainActor @Sendable () -> Void = { [movieStore, navigation] in
            guard selection.isCurrent(in: movieStore.ratingWriteContext) else { return }
            navigation.returnToMovieCollection(from: selection, revision: revision)
        }
        if let ratingHandoff {
            ratingHandoff.request(operation)
        } else {
            operation()
        }
    }
}
