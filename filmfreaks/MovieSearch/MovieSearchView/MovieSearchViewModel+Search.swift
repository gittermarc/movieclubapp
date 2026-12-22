import Foundation

extension MovieSearchViewModel {
    func startSearch(query: String, reset: Bool) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, isCurrent(context: currentContext) else { return }
        self.query = query
        cancelSearchWork()
        cancelDiscoveryWork()
        submittedSearchQuery = trimmed
        if reset {
            results = []
            currentPage = 1
            totalPages = 1
            totalResults = 0
            scrollPositionID = nil
        }
        errorMessage = nil
        if isSuspended {
            interruptedSearchQuery = trimmed
            return
        }

        let token = UUID()
        let context = currentContext
        activeSearchToken = token
        searchQueryInFlight = trimmed
        isLoading = true
        searchTask = Task { @MainActor [weak self] in
            await self?.performSearch(query: trimmed, token: token, context: context)
        }
    }

    func startLoadMore(query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canLoadMore(query: trimmed), isCurrent(context: currentContext) else { return }
        if isSuspended {
            interruptedPaginationQuery = trimmed
            return
        }
        paginationTask?.cancel()
        let paginationToken = UUID()
        activePaginationToken = paginationToken
        let nextPage = currentPage + 1
        let searchToken = activeSearchToken
        let context = currentContext
        paginationQueryInFlight = trimmed
        errorMessage = nil
        isLoadingMore = true
        paginationTask = Task { @MainActor [weak self] in
            await self?.loadMore(
                query: trimmed,
                page: nextPage,
                searchToken: searchToken,
                paginationToken: paginationToken,
                context: context
            )
        }
    }

    private func performSearch(query: String, token: UUID, context: MovieRatingWriteContext?) async {
        defer {
            if activeSearchToken == token {
                isLoading = false
                searchQueryInFlight = nil
                searchTask = nil
            }
        }
        guard activeSearchToken == token, isCurrent(context: context), !Task.isCancelled else { return }
        do {
            let response = try await dependencies.searchMoviesPaged(query, 1)
            guard activeSearchToken == token, isCurrent(context: context), !Task.isCancelled else { return }

            dependencies.addRecentQuery(query)
            recentQueries = dependencies.loadRecentQueries()
            results = response.results
            currentPage = response.page
            totalPages = response.total_pages
            totalResults = response.total_results
        } catch is CancellationError {
            if activeSearchToken == token, isCurrent(context: context) {
                interruptedSearchQuery = query
            }
        } catch TMDbError.missingAPIKey {
            guard activeSearchToken == token, isCurrent(context: context) else { return }
            errorMessage = "TMDb API-Key fehlt. Bitte TMDB_API_KEY in der Info.plist setzen."
        } catch {
            guard activeSearchToken == token, isCurrent(context: context), !Task.isCancelled else { return }
            errorMessage = MovieSearchFailureCopy.message(for: error,
                fallback: "Fehler bei der Suche. Bitte später nochmal versuchen.")
        }
    }

    private func loadMore(
        query: String,
        page: Int,
        searchToken: UUID,
        paginationToken: UUID,
        context: MovieRatingWriteContext?
    ) async {
        defer {
            if activePaginationToken == paginationToken {
                isLoadingMore = false
                paginationQueryInFlight = nil
                paginationTask = nil
            }
        }
        guard activeSearchToken == searchToken, activePaginationToken == paginationToken,
              isCurrent(context: context), !Task.isCancelled else { return }
        do {
            let response = try await dependencies.searchMoviesPaged(query, page)
            guard activeSearchToken == searchToken, activePaginationToken == paginationToken,
                  isCurrent(context: context), !Task.isCancelled else { return }

            let existingIds = Set(results.map(\.id))
            results.append(contentsOf: response.results.filter { !existingIds.contains($0.id) })
            currentPage = response.page
            totalPages = response.total_pages
            totalResults = response.total_results
        } catch is CancellationError {
            if activePaginationToken == paginationToken, isCurrent(context: context) {
                interruptedPaginationQuery = query
            }
        } catch {
            guard activeSearchToken == searchToken, activePaginationToken == paginationToken,
                  isCurrent(context: context), !Task.isCancelled else { return }
            errorMessage = MovieSearchFailureCopy.message(for: error,
                fallback: "Konnte nicht mehr laden. Bitte später nochmal versuchen.")
        }
    }
}

nonisolated enum MovieSearchFailureCopy {
    static func message(for error: Error, fallback: String) -> String {
        guard (error as? URLError)?.code == .notConnectedToInternet else { return fallback }
        return "Du bist offline. Prüfe deine Internetverbindung."
    }
}
