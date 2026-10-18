import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchViewModelLifecycleTests {
    typealias Fixture = MovieSearchLifecycleTestSupport

    @Test func completedSearchRetainsTextResultsPagesSortAndScrollWithoutNewRequests() async {
        var pages: [Int] = []
        let model = Fixture.model(search: { _, page in
            pages.append(page)
            return Fixture.response(id: page, page: page)
        })
        model.startSearch(query: " Alien ", reset: true)
        await model.searchTask?.value
        model.startLoadMore(query: "Alien")
        await model.paginationTask?.value
        model.selectedSort = .ratingLow
        model.scrollPositionID = 2
        let results = model.results
        model.suspend()
        model.resume()
        #expect(pages == [1, 2])
        #expect(model.query == " Alien ")
        #expect(model.results == results)
        #expect(model.currentPage == 2 && model.totalPages == 2 && model.totalResults == 2)
        #expect(model.selectedSort == .ratingLow && model.scrollPositionID == 2)
        #expect(!model.isLoading && !model.isLoadingMore)
    }

    @Test func leavingBeforeSearchWorkerStartsStillClearsAndResumesLoading() async throws {
        var calls = 0
        let model = Fixture.model(search: { _, _ in calls += 1; return Fixture.response(id: calls) })
        model.startSearch(query: "Alien", reset: true)
        let old = try #require(model.searchTask)
        #expect(model.isLoading)
        model.suspend()
        #expect(!model.isLoading)
        model.resume()
        await model.searchTask?.value
        await old.value
        #expect(calls == 1)
        #expect(model.results.map(\.id) == [1] && !model.isLoading)
    }

    @Test func interruptedSearchClearsLoadingAndResumesOnlyItsUnfinishedRequest() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        var calls = 0
        let model = Fixture.model(search: { _, _ in
            calls += 1
            let call = calls
            if call == 1 { await gate.wait() }
            return Fixture.response(id: call)
        })
        model.startSearch(query: "Alien", reset: true)
        let old = try #require(model.searchTask)
        try await dataSafetyEventually("The injected request must reach its suspension gate.") { gate.isHolding }
        model.query = "Unsubmitted edit"
        model.selectedSort = .titleZA
        model.scrollPositionID = 42
        model.suspend()
        #expect(!model.isLoading && !model.isLoadingMore && !model.isLoadingDiscovery)
        #expect(model.query == "Unsubmitted edit")
        #expect(model.selectedSort == .titleZA)
        #expect(model.scrollPositionID == 42)
        model.resume()
        await model.searchTask?.value
        #expect(model.results.map(\.id) == [2])
        #expect(model.query == "Unsubmitted edit")
        gate.release()
        await old.value
        #expect(model.results.map(\.id) == [2])
        model.suspend()
        model.resume()
        #expect(calls == 2)
        #expect(!model.isLoading)
    }

    @Test func paginationSuspendsWithoutLosingCompletedPagesAndResumesOnlyNextPage() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        var pages: [Int] = []
        let model = Fixture.model(search: { _, page in
            pages.append(page)
            let call = pages.count
            if call == 2 { await gate.wait() }
            return Fixture.response(id: page, page: page)
        })
        model.startSearch(query: "Alien", reset: true)
        await model.searchTask?.value
        model.selectedSort = .yearNewest
        model.scrollPositionID = 1
        model.startLoadMore(query: "Alien")
        let old = try #require(model.paginationTask)
        try await dataSafetyEventually("The injected request must reach its suspension gate.") { gate.isHolding }
        model.suspend()
        #expect(model.results.map(\.id) == [1])
        #expect(model.currentPage == 1)
        #expect(!model.isLoadingMore)
        model.resume()
        await model.paginationTask?.value
        gate.release()
        await old.value
        #expect(pages == [1, 2, 2])
        #expect(model.results.map(\.id) == [1, 2])
        #expect(model.currentPage == 2)
        #expect(model.selectedSort == .yearNewest)
        #expect(model.scrollPositionID == 1)
        #expect(!model.isLoadingMore)
    }

    @Test func liveContextGateRejectsSearchBeforeCollectionObserverAndAfterAToBToA() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        var historyWrites: [String] = []
        var live = Fixture.context()
        let firstA = live
        let model = Fixture.model(search: { _, _ in
            await gate.wait()
            return Fixture.response(id: 99)
        }, addHistory: { historyWrites.append($0) })
        model.contextProvider = { live }
        model.updateCollection(context: firstA, watched: [], backlog: [])
        model.startSearch(query: "Old A", reset: true)
        let old = try #require(model.searchTask)
        try await dataSafetyEventually("The injected request must reach its suspension gate.") { gate.isHolding }
        live = Fixture.context(group: "B")
        gate.release()
        await old.value
        #expect(model.results.isEmpty)
        #expect(historyWrites.isEmpty)
        #expect(!model.isLoading)
        model.updateCollection(context: live, watched: [], backlog: [])
        live = Fixture.context(group: "A")
        model.selectedSort = .ratingHigh
        model.scrollPositionID = 99
        model.updateCollection(context: live, watched: [], backlog: [])
        #expect(model.currentContext != firstA)
        #expect(model.query.isEmpty && model.results.isEmpty)
        #expect(model.currentPage == 1 && model.totalPages == 1)
        #expect(model.scrollPositionID == nil)
        #expect(model.selectedSort == .ratingHigh)
        #expect(model.recentQueries == ["Global history"])
    }

    @Test func delayedPaginationCannotAppendToReactivatedA() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let firstA = Fixture.context()
        let model = Fixture.model(search: { _, page in
            if page == 2 { await gate.wait() }
            return Fixture.response(id: page, page: page)
        })
        model.updateCollection(context: firstA, watched: [], backlog: [])
        model.startSearch(query: "Old", reset: true)
        await model.searchTask?.value
        model.startLoadMore(query: "Old")
        let old = try #require(model.paginationTask)
        try await dataSafetyEventually("The injected request must reach its suspension gate.") { gate.isHolding }
        model.updateCollection(context: Fixture.context(group: "B"), watched: [], backlog: [])
        model.updateCollection(context: Fixture.context(group: "A"), watched: [], backlog: [])
        model.startSearch(query: "New", reset: true)
        await model.searchTask?.value
        gate.release()
        await old.value
        #expect(model.results.map(\.id) == [1])
        #expect(model.currentPage == 1 && !model.isLoadingMore)
    }

    @Test func delayedSearchCannotReplaceResultsFromReactivatedA() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let model = Fixture.model(search: { query, _ in
            if query == "Old" { await gate.wait() }
            return Fixture.response(id: query == "Old" ? 1 : 2)
        })
        model.updateCollection(context: Fixture.context(), watched: [], backlog: [])
        model.startSearch(query: "Old", reset: true)
        let old = try #require(model.searchTask)
        try await dataSafetyEventually("The first A search must remain held.") { gate.isHolding }
        model.updateCollection(context: Fixture.context(group: "B"), watched: [], backlog: [])
        model.updateCollection(context: Fixture.context(group: "A"), watched: [], backlog: [])
        model.startSearch(query: "New", reset: true)
        await model.searchTask?.value
        gate.release()
        await old.value
        #expect(model.results.map(\.id) == [2])
        #expect(model.query == "New" && !model.isLoading)
        model.query = "Unsubmitted"
        #expect(!model.canLoadMore(query: model.query))
        model.startLoadMore(query: model.query)
        #expect(model.paginationTask == nil)
    }
}
