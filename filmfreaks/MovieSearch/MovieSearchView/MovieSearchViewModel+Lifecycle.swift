import Foundation

extension MovieSearchViewModel {
    var watchedKeys: Set<String> {
        Set(existingWatched.map(MovieSearchMapper.key(for:)))
    }

    var backlogKeys: Set<String> {
        Set(existingBacklog.map(MovieSearchMapper.key(for:)))
    }

    @discardableResult
    func updateCollection(
        context: MovieRatingWriteContext,
        watched: [Movie],
        backlog: [Movie]
    ) -> Bool {
        let changedContext = currentContext != context
        let previousRequest = discoveryRequest(regionCode: nil, preferredProviderIDs: [])
        if changedContext {
            cancelSearchWork()
            invalidateDiscovery()
            query = ""
            results = []
            currentPage = 1
            totalPages = 1
            totalResults = 0
            errorMessage = nil
            scrollPositionID = nil
            discoveryScrollPositionID = nil
            shelfScrollPositionIDs = [:]
            submittedSearchQuery = nil
        }
        currentContext = context
        if existingWatched != watched { existingWatched = watched }
        if existingBacklog != backlog { existingBacklog = backlog }
        let nextRequest = discoveryRequest(regionCode: nil, preferredProviderIDs: [])
        if MovieSearchDiscoveryInput(request: previousRequest) != MovieSearchDiscoveryInput(request: nextRequest) {
            invalidateDiscovery()
        }
        return changedContext
    }

    func isCurrent(context: MovieRatingWriteContext?) -> Bool {
        guard currentContext == context else { return false }
        guard let contextProvider else { return true }
        return contextProvider() == context
    }

    /// Ordinary disappearance keeps presentation state and remembers unfinished work.
    func suspend() {
        interruptedSearchQuery = searchQueryInFlight ?? interruptedSearchQuery
        interruptedPaginationQuery = paginationQueryInFlight ?? interruptedPaginationQuery
        let searchToResume = interruptedSearchQuery
        let pageToResume = interruptedPaginationQuery
        cancelSearchWork()
        interruptedSearchQuery = searchToResume
        interruptedPaginationQuery = pageToResume
        cancelDiscoveryWork()
        isSuspended = true
    }

    func resume() {
        guard isSuspended else { return }
        isSuspended = false
        guard isCurrent(context: currentContext) else { return }
        let searchToResume = interruptedSearchQuery
        let pageToResume = interruptedPaginationQuery
        interruptedSearchQuery = nil
        interruptedPaginationQuery = nil
        if let searchToResume {
            let displayedQuery = query
            startSearch(query: searchToResume, reset: false)
            query = displayedQuery
        } else if let pageToResume {
            startLoadMore(query: pageToResume)
        }
    }

    func cancelDiscoveryWork() {
        if discoveryRefreshTask != nil { discoveryNeedsRevalidation = true }
        discoveryTask?.cancel()
        discoveryTask = nil
        discoveryRefreshTask?.cancel()
        discoveryRefreshTask = nil
        activeDiscoveryToken = UUID()
        discoveryInputInFlight = nil
        isLoadingDiscovery = false
    }

    func invalidateDiscovery() {
        cancelDiscoveryWork()
        loadedDiscoveryInput = nil
        loadedDiscoveryAt = nil
        discoveryNeedsRevalidation = false
        currentDiscoveryInput = nil
        discoveryShelves = []
        discoveryError = nil
    }

    func discoveryRequest(
        localWatchedKeys: Set<String> = [],
        localBacklogKeys: Set<String> = [],
        regionCode: String?,
        preferredProviderIDs: Set<Int>
    ) -> MovieDiscoveryRequest {
        MovieDiscoveryRequest(
            existingWatched: existingWatched,
            existingBacklog: existingBacklog,
            localWatchedKeys: currentContext == nil ? localWatchedKeys : watchedKeys,
            localBacklogKeys: currentContext == nil ? localBacklogKeys : backlogKeys,
            regionCode: regionCode,
            preferredProviderIDs: preferredProviderIDs
        )
    }
}
