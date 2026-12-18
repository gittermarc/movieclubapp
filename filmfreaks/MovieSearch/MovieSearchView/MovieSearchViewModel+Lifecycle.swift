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
        if changedContext {
            cancelSearchWork()
            invalidateDiscovery()
            perspectives.reset()
            clubMode = .standard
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
        if let collection = discoveryBinding?.collection {
            let version = collection.discoveryReader.movieVersion
            if changedContext || version != collectionMovieVersion {
                collectionMovieVersion = version
                existingWatched = watched
                existingBacklog = backlog
            }
            return changedContext
        }
        let previousRequest = discoveryRequest(regionCode: nil, preferredProviderIDs: [])
        if existingWatched != watched { existingWatched = watched }
        if existingBacklog != backlog { existingBacklog = backlog }
        let nextRequest = discoveryRequest(regionCode: nil, preferredProviderIDs: [])
        let previous = MovieSearchDiscoveryInput(request: previousRequest)
        let next = MovieSearchDiscoveryInput(request: nextRequest)
        if previous != next && (!previous.hasSameFilters(as: next)
            || !dependencies.discovery.kinds.contains(.personalizedRecommendations)) {
            invalidateDiscovery()
        } else if previous.seedPlan != next.seedPlan {
            retireClubRow()
        }
        return changedContext
    }

    func isCurrent(context: MovieRatingWriteContext?) -> Bool {
        guard currentContext == context else { return false }
        if let binding = discoveryBinding {
            guard let collection = binding.collection else { return false }
            return collection.currentContext == context
        }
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
        club.interrupt()
        for task in discoveryTasks.values { task.cancel() }
        discoveryTasks = [:]
        discoveryTokens = [:]
        discoveryWaiters = [:]
        activeDiscoveryToken = UUID()
        for kind in Array(discoveryStates.keys) { discoveryStates[kind]?.interrupt() }
    }

    func invalidateDiscovery() {
        cancelDiscoveryWork()
        club.reset()
        pendingFilterKey = nil
        discoveryRead = nil
        currentDiscoveryInput = nil
        discoveryContext = nil
        discoveryStates = [:]
    }

    func discoveryRequest(
        localWatchedKeys: Set<String> = [],
        localBacklogKeys: Set<String> = [],
        regionCode: String?,
        preferredProviderIDs: Set<Int>
    ) -> MovieDiscoveryRequest {
        if currentContext != nil {
            return MovieSearchDiscoveryInput.request(watched: existingWatched, backlog: existingBacklog,
                                                     region: regionCode, providers: preferredProviderIDs)
        }
        return MovieDiscoveryRequest(
            existingWatched: existingWatched,
            existingBacklog: existingBacklog,
            localWatchedKeys: localWatchedKeys,
            localBacklogKeys: localBacklogKeys,
            regionCode: regionCode,
            preferredProviderIDs: preferredProviderIDs
        )
    }
}
