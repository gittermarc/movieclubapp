import Foundation

extension MovieSearchViewModel {
    func loadDiscoveryIfNeeded(
        query: String,
        isSearchFieldFocused: Bool,
        localWatchedKeys: Set<String>,
        localBacklogKeys: Set<String>,
        regionCode: String?,
        preferredProviderIDs: Set<Int> = [],
        force: Bool = false
    ) async {
        let request = discoveryRequest(
            localWatchedKeys: localWatchedKeys,
            localBacklogKeys: localBacklogKeys,
            regionCode: regionCode,
            preferredProviderIDs: preferredProviderIDs
        )
        let input = MovieSearchDiscoveryInput(request: request)
        if currentDiscoveryInput != input {
            invalidateDiscovery()
            currentDiscoveryInput = input
        }
        // Preferences invalidate hidden shelves too; loading waits for idle discovery.
        guard query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !isSearchFieldFocused, results.isEmpty, !isLoading,
              !isSuspended, isCurrent(context: currentContext), !Task.isCancelled else { return }

        if !force, loadedDiscoveryInput == input, discoveryIsFresh {
            if discoveryNeedsRevalidation, discoveryRefreshTask == nil {
                scheduleDiscoveryRevalidation(request: request, input: input, token: activeDiscoveryToken,
                                              context: currentContext)
            }
            return
        }
        if !force, discoveryInputInFlight == input, let discoveryTask {
            await discoveryTask.value
            return
        }
        cancelDiscoveryWork()
        let token = UUID()
        let context = currentContext
        activeDiscoveryToken = token
        discoveryInputInFlight = input
        isLoadingDiscovery = true
        discoveryError = nil
        let operation = Task { @MainActor [weak self] in
            guard let self else { return }
            await self.performDiscovery(request: request, input: input, force: force, token: token, context: context)
        }
        discoveryTask = operation
        await withTaskCancellationHandler {
            await operation.value
        } onCancel: {
            operation.cancel()
            Task { @MainActor [weak self] in
                guard let self, self.activeDiscoveryToken == token else { return }
                self.cancelDiscoveryWork()
            }
        }
    }

    var discoveryIsFresh: Bool {
        guard let loadedDiscoveryAt else { return false }
        let duration = discoveryShelves.contains(where: { $0.results.isEmpty })
            ? TMDbMetadataCachePolicy.negativeRecommendations.freshDuration
            : TMDbMetadataCachePolicy.recommendations.freshDuration
        return dependencies.now().timeIntervalSince(loadedDiscoveryAt) < duration
    }

    private func performDiscovery(
        request: MovieDiscoveryRequest,
        input: MovieSearchDiscoveryInput,
        force: Bool,
        token: UUID,
        context: MovieRatingWriteContext?
    ) async {
        defer {
            if activeDiscoveryToken == token {
                isLoadingDiscovery = false
                discoveryInputInFlight = nil
                discoveryTask = nil
            }
        }
        guard activeDiscoveryToken == token, isCurrent(context: context), !Task.isCancelled else { return }
        let result = await dependencies.loadDiscoveryShelves(request, force)
        guard activeDiscoveryToken == token, isCurrent(context: context), !Task.isCancelled,
              currentDiscoveryInput == input else { return }
        applyDiscovery(result, input: input)
        discoveryNeedsRevalidation = result.usedStaleCache && !force
        if discoveryNeedsRevalidation {
            scheduleDiscoveryRevalidation(request: request, input: input, token: token, context: context)
        }
    }

    private func applyDiscovery(_ result: MovieDiscoveryLoadResult, input: MovieSearchDiscoveryInput) {
        discoveryShelves = result.shelves
        loadedDiscoveryInput = input
        loadedDiscoveryAt = result.shelves.compactMap(\.lastUpdated).min() ?? dependencies.now()
        discoveryError = result.shelves.contains(where: { $0.hasVisibleContent })
            ? nil : result.shelves.compactMap(\.errorMessage).first
    }

    func loadRecommendationsIfNeeded(
        query: String,
        isSearchFieldFocused: Bool,
        localWatchedKeys: Set<String>,
        localBacklogKeys: Set<String>,
        regionCode: String? = nil,
        force: Bool = false
    ) async {
        await loadDiscoveryIfNeeded(
            query: query,
            isSearchFieldFocused: isSearchFieldFocused,
            localWatchedKeys: localWatchedKeys,
            localBacklogKeys: localBacklogKeys,
            regionCode: regionCode,
            force: force
        )
    }

    private func scheduleDiscoveryRevalidation(
        request: MovieDiscoveryRequest,
        input: MovieSearchDiscoveryInput,
        token: UUID,
        context: MovieRatingWriteContext?
    ) {
        discoveryRefreshTask?.cancel()
        discoveryRefreshTask = Task { @MainActor [weak self] in
            guard let self else { return }
            defer {
                if self.activeDiscoveryToken == token { self.discoveryRefreshTask = nil }
            }
            guard self.isCurrent(context: context), !Task.isCancelled else { return }
            let refreshed = await self.dependencies.loadDiscoveryShelves(request, true)
            guard self.activeDiscoveryToken == token, self.isCurrent(context: context),
                  self.currentDiscoveryInput == input, !Task.isCancelled else { return }
            self.applyDiscovery(refreshed, input: input)
            self.discoveryNeedsRevalidation = false
        }
    }
}
