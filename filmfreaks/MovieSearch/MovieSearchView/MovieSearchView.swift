internal import SwiftUI

/// Embeddable content. The host retains the model across ordinary presentations.
struct MovieSearchView: View {
    let focusRequestID: UUID?
    let title: String
    @StateObject var viewModel: MovieSearchViewModel
    @ObservedObject var collection: MovieSearchCollection
    @EnvironmentObject var feedback: MovieFeedbackStore
    @StateObject var feedbackActions = MovieFeedbackActions()
    @StateObject var keyboard = KeyboardMonitor()
    @Environment(\.scenePhase) var scenePhase
    @EnvironmentObject private var displaySettings: DisplaySettings
    private var appearanceReader = AppearancePaletteReader()
    @MovieDetailAccessibility var accessibility

    @State var resultsModel = MovieSearchResultsModel()
    @StateObject var detailPresentation = MovieSearchDetailPresentation()
    @State var toastMessage: String?
    @State var showToast = false
    @State var toastID = UUID()
    @State var isVisible = false
    @State private var lastFocusedRequestID: UUID?
    @State var showScanner = false
    @State var scannerContext: MovieSearchActionContext?
    @State var scannerError: String?
    @State var showScannerError = false
    @State var scannerCandidates: [String] = []
    @State var candidatePickerItems: [String] = []
    @State var showCandidatePicker = false
    @State var candidateContext: MovieSearchActionContext?
    @State var lastTappedScanText: String?
    @FocusState var isSearchFieldFocused: Bool

    init(viewModel: MovieSearchViewModel, collection: MovieSearchCollection, focusRequestID: UUID? = nil,
         title: String = "Film suchen") {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.collection = collection
        self.focusRequestID = focusRequestID
        self.title = title
    }

    var query: String {
        get { viewModel.query }
        nonmutating set { viewModel.query = newValue }
    }

    var selectedSort: MovieSearchSortOption {
        get { viewModel.selectedSort }
        nonmutating set { viewModel.selectedSort = newValue }
    }

    var searchSurface: some View {
        ZStack {
            MovieSearchCanvas()
            if viewModel.currentContext == collection.currentContext {
                VStack(spacing: 0) {
                    stickySearchHeader
                    if viewState.showsDiscovery {
                        let context = collection.actionContext
                        let generation = viewModel.perspectives.actions
                        MovieFeedbackStatusView(store: feedback, actions: feedbackActions,
                                                writeContext: context.writeContext,
                                                origin: .discovery(context, generation: generation)) {
                            acceptsDiscoveryAction(context) && viewModel.perspectives.actions == generation
                        }
                    }
                    searchContent
                        .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .top)
                }
                .appSectionReadableWidth()
            }
        }
    }

    private var navigationBackground: AnyShapeStyle {
        if let surface = appearanceReader.customPalette(for: displaySettings)?.shellSurface {
            return AnyShapeStyle(surface.header)
        }
        if accessibility.reduceTransparency || accessibility.increasedContrast {
            return AnyShapeStyle(Color(.systemBackground))
        }
        return AnyShapeStyle(.ultraThinMaterial)
    }

    var body: some View {
        applyingPresentations(to: searchSurface)
        .modifier(MovieSearchAppearance())
        .environment(\.posterImageScope, collection.posterImageScope(for: collection.actionContext))
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarBackground(navigationBackground, for: .navigationBar)
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onAppear(perform: appear)
        .task(id: focusRequestID) {
            guard let request = focusRequestID, request != lastFocusedRequestID else { return }
            synchronizeCollection()
            let context = collection.actionContext
            await Task.yield()
            guard !Task.isCancelled, isVisible, focusRequestID == request,
                  accepts(context) else { return }
            isSearchFieldFocused = true
            lastFocusedRequestID = request
        }
        .onDisappear {
            isVisible = false
            viewModel.suspend()
            viewModel.discoveryVisibilityProvider = nil
        }
        .onChange(of: collection.revision) { _, _ in collectionChanged() }
        .onChange(of: collection.actionContext) { old, new in
            if old != new { resetPresentations() }
        }
        .onChange(of: viewModel.results) { _, _ in updateResultsModel() }
        .onChange(of: selectedSort) { _, _ in updateResultsModel() }
        .onChange(of: query) { _, value in
            viewModel.setDiscoveryVisible(shouldShowDiscovery && isVisible && scenePhase == .active)
            if value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                viewModel.clearSearch()
                requestDiscovery()
            }
        }
        .onChange(of: isSearchFieldFocused) { _, _ in
            viewModel.setDiscoveryVisible(shouldShowDiscovery && isVisible && scenePhase == .active)
            requestDiscovery()
        }
        .modifier(MovieSearchPreferenceObservation(collection: collection, defaults: DataSafetyRuntime.defaults) {
            requestDiscovery()
        })
        .onChange(of: scenePhase) { _, phase in
            viewModel.discoverySceneIsActive = phase == .active
            if phase == .active, isVisible {
                collectionChanged()
                viewModel.resume()
                requestDiscovery()
            } else if phase != .active {
                viewModel.suspend()
            }
        }
    }

    @ViewBuilder
    var searchContent: some View {
        let context = collection.actionContext
        if viewState.showsIdleSurface {
            let cards = viewModel.clubCards
            let visibility = feedback.visibility(for: context.writeContext)
            MovieSearchIdleContentView(
                viewState: viewState, recentQueries: viewModel.recentQueries,
                discoveryRows: viewModel.discoveryRows,
                clubCards: cards,
                canHide: visibility.canHide && cards?.feedbackRevision == visibility.revision,
                scrollPositionID: $viewModel.discoveryScrollPositionID,
                shelfScrollPosition: { kind in
                    Binding(
                        get: { viewModel.shelfScrollPositionIDs[kind.rawValue] },
                        set: { viewModel.updateShelfAnchor($0, for: kind, cards: cards, context: context) }
                    )
                },
                membershipState: membershipState(for:),
                onRecentQueryTap: { term in guard accepts(context) else { return }; handleRecentQueryTap(term) },
                onClearHistory: handleClearHistory,
                onRefreshDiscovery: { kind in
                    guard accepts(context) else { return }
                    if kind == nil || kind == .personalizedRecommendations {
                        guard cards == viewModel.clubCards else { return }
                    }
                    handleDiscoveryRefresh(kind: kind)
                },
                onToggleMode: { mode in
                    guard accepts(context), cards == viewModel.clubCards else { return }
                    viewModel.toggleClubMode(from: mode, context: context)
                },
                onSelectPerspective: { previous, next in
                    guard isVisible, scenePhase == .active, detailPresentation.destination == nil,
                          accepts(context), previous == cards,
                          viewModel.selectPerspective(next, from: previous, context: context) else { return }
                    requestDiscovery(kind: .personalizedRecommendations)
                },
                onCardAction: { item, action in
                    handleDiscoveryCard(item, action: action, context: context, visibility: visibility)
                }
            )
        } else {
            MovieSearchResultsContentView(
                viewState: viewState, errorMessage: errorMessage,
                results: resultsModel.sortedResults, canLoadMore: canLoadMore,
                isLoadingMore: viewModel.isLoadingMore, totalResults: viewModel.totalResults,
                selectedSort: $viewModel.selectedSort,
                keyboardHeight: keyboard.height, keyboardAnimationDuration: keyboard.animationDuration,
                scrollPositionID: $viewModel.scrollPositionID,
                membershipState: membershipState(for:),
                onLoadMore: { guard accepts(context) else { return }; startLoadMore() },
                onRetry: { [token = viewModel.activeSearchToken] in
                    guard isVisible, scenePhase == .active, accepts(context),
                          viewModel.activeSearchToken == token, errorMessage != nil,
                          !viewModel.isLoading, viewModel.results.isEmpty else { return }
                    isSearchFieldFocused = false
                    startSearch(reset: true)
                },
                onOpenDetail: { openDetail($0, context: context) },
                onAddToWatched: { handleAdd($0, to: .watched, context: context) },
                onAddToBacklog: { handleAdd($0, to: .backlog, context: context) }
            )
        }
    }

    private var stickySearchHeader: some View {
        MovieSearchStickyHeaderView(
            query: $viewModel.query,
            isLoading: viewModel.isLoading,
            focusBinding: $isSearchFieldFocused,
            onSubmit: { isSearchFieldFocused = false; startSearch(reset: true) },
            onClear: clearSearch, onScanTap: handleScanTap
        )
    }
}
