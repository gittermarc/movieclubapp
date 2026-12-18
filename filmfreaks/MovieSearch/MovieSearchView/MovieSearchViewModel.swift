import Combine
import Foundation

@MainActor
final class MovieSearchViewModel: ObservableObject {

    nonisolated struct Dependencies {
        var searchMoviesPaged: (String, Int) async throws -> TMDbSearchResponse
        var loadRecentQueries: () -> [String]
        var addRecentQuery: (String) -> Void
        var clearRecentQueries: () -> Void
        var discovery: MovieDiscoveryClient
        var now: () -> Date
        var rankClub: @Sendable (MovieDiscoveryShelfValue, MovieDiscoveryRequest, MovieTasteInput?, Set<Int>)
            async -> MovieDiscoveryShelfValue = { value, request, input, hiddenIDs in
                value.ranked(for: request, input: input, hiddenIDs: hiddenIDs)
            }
        var makeSearchMetadata: (@MainActor () -> MovieMetadataLoadCoordinator)? = nil

        nonisolated static var live: Dependencies {
            return Dependencies(
                searchMoviesPaged: { query, page in
                    try await TMDbAPI.shared.searchMoviesPaged(query: query, page: page)
                },
                loadRecentQueries: {
                    SearchHistoryManager.load()
                },
                addRecentQuery: { query in
                    SearchHistoryManager.add(query: query)
                },
                clearRecentQueries: {
                    SearchHistoryManager.clear()
                },
                discovery: .live,
                now: {
                    Date()
                }
            )
        }
    }

    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var results: [TMDbMovieResult] = []

    @Published var currentPage: Int = 1
    @Published var totalPages: Int = 1
    @Published var totalResults: Int = 0
    @Published var isLoadingMore: Bool = false

    @Published var recentQueries: [String]
    @Published var query: String = "" {
        didSet {
            if !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { setDiscoveryVisible(false) }
        }
    }
    @Published var selectedSort: MovieSearchSortOption = .relevance
    @Published var scrollPositionID: Int?
    @Published var discoveryScrollPositionID: String?
    @Published var shelfScrollPositionIDs: [String: Int] = [:]

    @Published var discoveryStates: [MovieDiscoveryShelfKind: MovieDiscoveryShelfState] = [:]
    @Published var clubMode: MovieRecommendationMode = .standard

    @Published var existingWatched: [Movie]
    @Published var existingBacklog: [Movie]
    var currentContext: MovieRatingWriteContext?
    /// Reads the real store activation before SwiftUI's next collection update.
    var contextProvider: (() -> MovieRatingWriteContext)?

    var searchTask: Task<Void, Never>?
    var paginationTask: Task<Void, Never>?
    var discoveryTasks: [MovieDiscoveryShelfKind: Task<Void, Never>] = [:]
    var discoveryTokens: [MovieDiscoveryShelfKind: UUID] = [:]
    var discoveryWaiters: [MovieDiscoveryShelfKind: UUID] = [:]
    var discoveryContext: MovieRatingWriteContext?
    var discoveryIsVisible = false
    var discoveryInputProvider: (() -> MovieSearchDiscoveryInput)?
    var discoveryVisibilityProvider: (() -> Bool)?
    var discoveryBinding: MovieSearchDiscoveryBinding?
    @Published var discoveryRead: MovieSearchDiscoveryRead?
    var pendingFilterKey: MovieSearchReadKey?
    let perspectives = MovieSearchPerspectiveState()
    let club = MovieSearchClubProjection()
    var collectionMovieVersion: UUID?
    var discoverySceneIsActive = true
    var activeSearchToken: UUID = UUID()
    var activePaginationToken: UUID = UUID()
    var activeDiscoveryToken: UUID = UUID()
    var isSuspended = false
    var searchQueryInFlight: String?
    var submittedSearchQuery: String?
    var paginationQueryInFlight: String?
    var interruptedSearchQuery: String?
    var interruptedPaginationQuery: String?
    var currentDiscoveryInput: MovieSearchDiscoveryInput?

    let dependencies: Dependencies

    init(
        existingWatched: [Movie],
        existingBacklog: [Movie] = [],
        dependencies: Dependencies
    ) {
        self.existingWatched = existingWatched
        self.existingBacklog = existingBacklog
        self.dependencies = dependencies
        self.recentQueries = dependencies.loadRecentQueries()
    }

    convenience init(
        existingWatched: [Movie],
        existingBacklog: [Movie] = []
    ) {
        self.init(
            existingWatched: existingWatched,
            existingBacklog: existingBacklog,
            dependencies: .live
        )
    }

    func cancelTasks() {
        suspend()
    }

    func clearSearch() {
        cancelSearchWork()
        query = ""
        scrollPositionID = nil
        submittedSearchQuery = nil
        results = []
        errorMessage = nil
        currentPage = 1
        totalPages = 1
        totalResults = 0
        isLoading = false
        isLoadingMore = false
    }

    func cancelSearchWork() {
        searchTask?.cancel()
        searchTask = nil
        paginationTask?.cancel()
        paginationTask = nil
        activeSearchToken = UUID()
        activePaginationToken = UUID()
        searchQueryInFlight = nil
        paginationQueryInFlight = nil
        interruptedSearchQuery = nil
        interruptedPaginationQuery = nil
        isLoading = false
        isLoadingMore = false
    }

    func clearRecentQueries() {
        dependencies.clearRecentQueries()
        recentQueries = []
    }

    func canLoadMore(query: String) -> Bool {
        currentPage < totalPages
            && !isLoading
            && !isLoadingMore
            && !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && query.trimmingCharacters(in: .whitespacesAndNewlines) == submittedSearchQuery
    }

    func shouldShowDiscovery(query: String, isSearchFieldFocused: Bool) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty && results.isEmpty && !isLoading && !isSearchFieldFocused
    }

    func shouldShowRecommendations(query: String, isSearchFieldFocused: Bool) -> Bool {
        shouldShowDiscovery(query: query, isSearchFieldFocused: isSearchFieldFocused)
    }
}
