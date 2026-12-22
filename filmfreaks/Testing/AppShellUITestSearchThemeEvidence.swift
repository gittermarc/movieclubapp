#if DEBUG && targetEnvironment(simulator)
import Foundation

/// Capture only at explicit checkpoints. Full local responses and keys stay
/// in memory. The UI test sees only verdicts, numeric IDs and request counts.
nonisolated struct SearchThemeEvidence: Equatable {
    let context: MovieRatingWriteContext?
    let profile: UUID?
    let query: String
    let submitted: String?
    let sort: String
    let results: [TMDbMovieResult]
    let page: Int
    let total: Int
    let error: String?
    let search: UUID
    let pagination: UUID
    let resultAnchor: Int?
    let discoveryAnchor: String?
    let anchors: [String: Int]
    let key: MovieSearchReadKey?
    let perspective: MovieRecommendationPerspective
    let generation: UUID
    let waiters: [MovieDiscoveryShelfKind: UUID]
    let shelves: [MovieDiscoveryShelfKind: MovieDiscoveryShelfState]
    let pages: [Int]
    let localRequests: [MovieDiscoveryShelfKind: Int]
    let subscriptions: Int?
    let popularSubscriptions: Int?
    let requests: Int?
    let focus: String

    var pageLabel: String { pages.isEmpty ? "none" : pages.map { String($0) }.joined(separator: ",") }

    @MainActor
    init(_ fixture: AppShellUITestFixture, _ trace: AppShellUITestSearchTrace) {
        let model = fixture.searchViewModel
        context = model.currentContext
        profile = fixture.userStore.selectedUser?.id
        query = model.query
        submitted = model.submittedSearchQuery
        sort = model.selectedSort.rawValue
        results = model.results
        page = model.currentPage
        total = model.totalResults
        error = model.errorMessage
        search = model.activeSearchToken
        pagination = model.activePaginationToken
        resultAnchor = model.scrollPositionID
        discoveryAnchor = model.discoveryScrollPositionID
        anchors = model.shelfScrollPositionIDs
        key = model.discoveryRead?.key
        perspective = model.perspectives.current
        generation = model.perspectives.generation
        waiters = model.discoveryWaiters
        shelves = model.discoveryStates
        pages = trace.pages
        localRequests = fixture.discoveryProgress?.counts ?? trace.shelfRequests
        subscriptions = fixture.recommendations?.subscriptions
        popularSubscriptions = fixture.recommendations?.popularSubscriptions
        requests = fixture.recommendations?.requests
        // Inside the visible search view this provider reads the real FocusState.
        if let unfocused = model.discoveryVisibilityProvider?(), !model.isSuspended {
            focus = unfocused ? "idle" : "focused"
        } else {
            focus = "unmounted"
        }
    }
}
#endif
