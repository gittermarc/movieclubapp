import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchViewModelTests {

    @Test func discoveryLoadsShelvesWhenIdle() async {
        var discoveryCalls = 0
        let now = makeDate(day: 9)

        let viewModel = MovieSearchViewModel(
            existingWatched: [],
            dependencies: makeDependencies(
                loadDiscoveryShelves: { request, force in
                    discoveryCalls += 1
                    #expect(request.localWatchedKeys.isEmpty)
                    #expect(force == false)
                    return MovieDiscoveryLoadResult(
                        shelves: [
                            MovieDiscoveryShelf(
                                kind: .popular,
                                subtitle: "Beliebt",
                                results: [
                                    self.makeResult(id: 10, title: "Popular One"),
                                    self.makeResult(id: 11, title: "Popular Two")
                                ],
                                lastUpdated: now,
                                freshness: .fresh
                            )
                        ],
                        usedStaleCache: false
                    )
                },
                now: { now }
            )
        )

        await viewModel.loadDiscoveryIfNeeded(
            query: "",
            isSearchFieldFocused: false,
            localWatchedKeys: [],
            localBacklogKeys: [],
            regionCode: "DE"
        )

        #expect(discoveryCalls == 1)
        #expect(viewModel.discoveryShelves.map(\.kind) == [.popular])
        #expect(viewModel.discoveryShelves.first?.results.map(\.id) == [10, 11])
        #expect(viewModel.discoveryShelves.first?.lastUpdated == now)
    }

    @Test func newSearchResetsResultsAndPaginationState() async throws {
        var calls: [(String, Int)] = []

        let viewModel = MovieSearchViewModel(
            existingWatched: [],
            dependencies: makeDependencies(
                searchMoviesPaged: { query, page in
                    calls.append((query, page))
                    switch (query, page) {
                    case ("Alien", 1):
                        return self.makeResponse(
                            page: 1,
                            totalPages: 3,
                            totalResults: 6,
                            results: [self.makeResult(id: 1, title: "Alien")]
                        )
                    case ("Alien", 2):
                        return self.makeResponse(
                            page: 2,
                            totalPages: 3,
                            totalResults: 6,
                            results: [self.makeResult(id: 2, title: "Aliens")]
                        )
                    case ("Blade Runner", 1):
                        return self.makeResponse(
                            page: 1,
                            totalPages: 1,
                            totalResults: 1,
                            results: [self.makeResult(id: 9, title: "Blade Runner")]
                        )
                    default:
                        Issue.record("Unexpected search call: \(query) page \(page)")
                        return self.makeResponse(page: 1, totalPages: 1, totalResults: 0, results: [])
                    }
                }
            )
        )

        viewModel.startSearch(query: "Alien", reset: true)
        try await waitForTask(#require(viewModel.searchTask))
        viewModel.startLoadMore(query: "Alien")
        try await waitForTask(#require(viewModel.paginationTask))

        #expect(viewModel.results.map(\.id) == [1, 2])
        #expect(viewModel.currentPage == 2)
        #expect(viewModel.totalPages == 3)

        viewModel.startSearch(query: "Blade Runner", reset: true)
        try await waitForTask(#require(viewModel.searchTask))

        #expect(viewModel.results.map(\.id) == [9])
        #expect(viewModel.currentPage == 1)
        #expect(viewModel.totalPages == 1)
        #expect(viewModel.totalResults == 1)
        #expect(viewModel.isLoadingMore == false)
        #expect(calls.map { "\($0.0)#\($0.1)" } == ["Alien#1", "Alien#2", "Blade Runner#1"])
    }

    @Test func paginationLoadsNextPageOnlyWhenAllowed() async throws {
        var calls: [(String, Int)] = []

        let viewModel = MovieSearchViewModel(
            existingWatched: [],
            dependencies: makeDependencies(
                searchMoviesPaged: { query, page in
                    calls.append((query, page))
                    switch page {
                    case 1:
                        return self.makeResponse(
                            page: 1,
                            totalPages: 2,
                            totalResults: 3,
                            results: [self.makeResult(id: 1, title: "First")]
                        )
                    case 2:
                        return self.makeResponse(
                            page: 2,
                            totalPages: 2,
                            totalResults: 3,
                            results: [
                                self.makeResult(id: 2, title: "Second"),
                                self.makeResult(id: 3, title: "Third")
                            ]
                        )
                    default:
                        Issue.record("Unexpected page \(page)")
                        return self.makeResponse(page: 1, totalPages: 1, totalResults: 0, results: [])
                    }
                }
            )
        )

        viewModel.startLoadMore(query: "   ")
        if let task = viewModel.paginationTask { try await waitForTask(task) }
        #expect(calls.isEmpty)

        viewModel.startSearch(query: "Matrix", reset: true)
        try await waitForTask(#require(viewModel.searchTask))
        viewModel.startLoadMore(query: "Matrix")
        try await waitForTask(#require(viewModel.paginationTask))
        viewModel.startLoadMore(query: "Matrix")
        if let task = viewModel.paginationTask { try await waitForTask(task) }

        #expect(calls.map { "\($0.0)#\($0.1)" } == ["Matrix#1", "Matrix#2"])
        #expect(viewModel.results.map(\.id) == [1, 2, 3])
        #expect(viewModel.currentPage == 2)
        #expect(viewModel.totalPages == 2)
    }

    @Test func staleSearchResultsDoNotOverrideNewerSearch() async throws {
        let oldResponse = SnapshotBuildTestGate()
        defer { oldResponse.release() }
        let viewModel = MovieSearchViewModel(
            existingWatched: [],
            dependencies: makeDependencies(
                searchMoviesPaged: { query, _ in
                    if query == "Old Query" {
                        await oldResponse.wait()
                        return self.makeResponse(
                            page: 1,
                            totalPages: 1,
                            totalResults: 1,
                            results: [self.makeResult(id: 1, title: "Old Result")]
                        )
                    }

                    return self.makeResponse(
                        page: 1,
                        totalPages: 1,
                        totalResults: 1,
                        results: [self.makeResult(id: 2, title: "New Result")]
                    )
                }
            )
        )

        viewModel.startSearch(query: "Old Query", reset: true)
        let oldTask = try #require(viewModel.searchTask)
        do {
            try await dataSafetyEventually("The old search must start before it is replaced.") {
                oldResponse.isHolding
            }
        } catch {
            oldResponse.release()
            await oldTask.value
            throw error
        }
        viewModel.startSearch(query: "New Query", reset: true)
        do {
            try await waitForTask(#require(viewModel.searchTask))
        } catch {
            oldResponse.release()
            await oldTask.value
            throw error
        }
        oldResponse.release()
        try await waitForTask(oldTask)

        #expect(viewModel.results.map(\.id) == [2])
        #expect(viewModel.results.map(\.title) == ["New Result"])
    }

    private func makeDependencies(
        searchMoviesPaged: ((String, Int) async throws -> TMDbSearchResponse)? = nil,
        loadRecentQueries: (() -> [String])? = nil,
        addRecentQuery: ((String) -> Void)? = nil,
        clearRecentQueries: (() -> Void)? = nil,
        loadDiscoveryShelves: ((MovieDiscoveryRequest, Bool) async -> MovieDiscoveryLoadResult)? = nil,
        now: (() -> Date)? = nil
    ) -> MovieSearchViewModel.Dependencies {
        MovieSearchViewModel.Dependencies(
            searchMoviesPaged: searchMoviesPaged ?? { _, _ in
                self.makeResponse(page: 1, totalPages: 1, totalResults: 0, results: [])
            },
            loadRecentQueries: loadRecentQueries ?? { [] },
            addRecentQuery: addRecentQuery ?? { _ in },
            clearRecentQueries: clearRecentQueries ?? { },
            discovery: MovieDiscoverySnapshotTestClient.client(now: now ?? { Date() }, load: loadDiscoveryShelves ?? { _, _ in
                MovieDiscoveryLoadResult(shelves: [], usedStaleCache: false)
            }),
            now: now ?? { Date() }
        )
    }

    private func makeResponse(
        page: Int,
        totalPages: Int,
        totalResults: Int,
        results: [TMDbMovieResult]
    ) -> TMDbSearchResponse {
        TMDbSearchResponse(
            page: page,
            results: results,
            total_pages: totalPages,
            total_results: totalResults
        )
    }

    private func makeResult(id: Int, title: String) -> TMDbMovieResult {
        TMDbMovieResult(
            id: id,
            title: title,
            release_date: "2024-01-01",
            vote_average: 7.0,
            poster_path: nil
        )
    }

    private func makeDate(day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let components = DateComponents(
            calendar: calendar,
            timeZone: calendar.timeZone,
            year: 2026,
            month: 4,
            day: day,
            hour: 12,
            minute: 0,
            second: 0
        )
        return calendar.date(from: components) ?? .distantPast
    }

    private func waitForTask(_ operation: Task<Void, Never>) async throws {
        let completed = TestEventCounter()
        let observation = Task {
            await operation.value
            completed.increment()
        }
        do {
            try await completed.wait()
            await observation.value
        } catch {
            operation.cancel()
            await observation.value
            throw error
        }
    }
}
