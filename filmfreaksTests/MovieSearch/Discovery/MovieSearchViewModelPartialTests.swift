import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchViewModelPartialTests {
    typealias Fixture = MovieDiscoveryProgressTestSupport
    typealias History = MovieDiscoveryOriginFixture
    typealias Header = MovieSearchDiscoverySectionHeaderView
    private let kind = MovieDiscoveryShelfKind.personalizedRecommendations
    private let message = "Eine Quelle ist nicht verfügbar."

    private func partial(filtered: Bool = false) -> MovieDiscoveryShelfValue {
        let request = History.request(backlog: filtered ? [MovieTasteClubFixture.film(201, [])] : [])
        let response = MovieDiscoveryResponse(kind: kind, results: [History.hit(201, genres: [28, 12])],
            generatedAt: Fixture.date, seedIDs: [11, 12, 13],
            origins: History.origins.filter { $0.movieID == 201 })
        return MovieDiscoveryStoredResponse(response: response, freshness: nil,
            freshUntil: Fixture.date, usableUntil: Fixture.date.addingTimeInterval(60),
            isPartial: true).value(for: request)
    }

    @Test func firstPartialStaysRetryableAndExpiresWithoutAutomaticRevalidation() async throws {
        let source = MovieDiscoveryProgressTestSource(kinds: [kind])
        defer { source.finishAll() }
        var now = Fixture.date
        let model = Fixture.model(source, now: { now })
        defer { model.suspend() }
        let context = MovieRatingWriteContext(groupId: MovieTasteClubFixture.group,
                                              activationID: MovieTasteClubFixture.id(6))
        model.updateCollection(context: context, watched: History.request().existingWatched, backlog: [])
        let initial = Task { await Fixture.load(model) }
        try await dataSafetyEventually("The local row must start.") { source.calls.count == 1 }
        source.send(.partial(partial(), message: message), call: 0, finish: true)
        await initial.value
        let row = try #require(model.discoveryRows.first)
        #expect(row.phase == .partial)
        #expect(Header.statusText(for: row) == "Vorschläge nur teilweise geladen")
        #expect(row.canRetry && !row.isBusy)
        #expect(row.shelf.results.map(\.id) == [201])
        #expect(row.shelf.origins.map(\.seedID) == [11, 12])
        #expect(row.shelf.origins.map(\.position) == [1, 2])
        #expect(row.shelf.isPartial && row.shelf.freshness == nil)
        #expect(model.discoveryShelves.first?.errorMessage == message)
        #expect(!model.discoveryNeedsRevalidation)
        now = now.addingTimeInterval(60)
        model.suspend()
        model.resume()
        #expect(model.discoveryRows.first?.phase == .partial)
        try #require(!row.needsAutomaticLoad(at: now))
        await Fixture.load(model)
        now = now.addingTimeInterval(1)
        let expired = try #require(model.discoveryRows.first)
        #expect(expired.phase == .failed && expired.value == nil)
        #expect(Header.statusText(for: expired) == "Laden fehlgeschlagen")
        #expect(expired.canRetry && expired.errorMessage != nil)
        try #require(!expired.needsAutomaticLoad(at: now))
        await Fixture.load(model)
        #expect(source.calls.count == 1)

        let retry = Task { await Fixture.load(model, force: true, kind: kind) }
        try await dataSafetyEventually("The user retry must start.") { source.calls.count == 2 }
        #expect(source.calls[1].force)
        source.send(.loaded(Fixture.value(kind, id: 21)), call: 1, finish: true)
        await retry.value
        #expect(model.discoveryRows.first?.phase == .ready)
        #expect(model.discoveryShelves.first?.results.map(\.id) == [21])
        #expect(model.discoveryShelves.first?.errorMessage == nil)
        #expect(model.discoveryShelves.first?.isPartial == false)
    }

    @Test func completeCardsWinOnlyThroughTheirOriginalDeadline() {
        let date = Fixture.date
        let deadline = date.addingTimeInterval(10)
        let complete = Fixture.value(kind, id: 10, stale: true, usableUntil: deadline)
        let negative = Fixture.value(kind, id: nil)
        var row = MovieDiscoveryShelfState(kind: kind, subtitle: nil)
        row.apply(.loaded(complete), at: date)
        row.begin(at: date, force: true)
        row.apply(.cached(negative, revalidating: true), at: date)
        row.apply(.partial(partial(), message: message), at: deadline)
        #expect(row.phase == .failed && row.canRetry)
        #expect(Header.statusText(for: row).contains("bisherige Vorschläge"))
        #expect(row.shelf.results.map(\.id) == [10])
        #expect(row.shelf.freshness == .stale && !row.shelf.isPartial)
        #expect(row.shelf.errorMessage == message)
        row.begin(at: deadline, force: true)
        row.apply(.partial(partial(), message: message), at: deadline.addingTimeInterval(1))
        #expect(row.phase == .partial)
        #expect(row.shelf.results.map(\.id) == [201])
        #expect(row.shelf.freshness == nil)
    }

    @Test func filteredPartialDoesNotConfirmAnEmptyResultAndNegativeCacheCannotHidePartialCards() {
        let date = Fixture.date
        let negative = Fixture.value(kind, id: nil)
        var row = MovieDiscoveryShelfState(kind: kind, subtitle: nil)
        row.apply(.cached(negative, revalidating: true), at: date)
        row.apply(.partial(partial(filtered: true), message: message), at: date)
        #expect(row.phase == .partial && row.canRetry)
        #expect(row.shelf.results.isEmpty && row.shelf.errorMessage == message)
        #expect(row.shelf.origins.isEmpty)
        #expect(row.value?.unfilteredResponse?.results.map(\.id) == [201])
        #expect(row.value?.unfilteredResponse?.origins?.map(\.seedID) == [11, 12])
        row.begin(at: date, force: true)
        row.apply(.partial(partial(), message: message), at: date)
        row.begin(at: date, force: true)
        row.apply(.failed(kind, message: message, fallback: negative), at: date)
        #expect(row.phase == .partial && row.shelf.results.map(\.id) == [201])
        row.begin(at: date, force: true)
        row.apply(.loaded(negative), at: date)
        #expect(row.phase == .empty && !row.canRetry)
        #expect(row.shelf.errorMessage == nil)
    }

    @Test func aLocallyExcludedPositiveCacheCannotDisplaceVisiblePartialResults() {
        let date = Fixture.date
        let known = MovieSearchLifecycleTestSupport.result(id: 10)
        let request = History.request(backlog: [MovieTasteClubFixture.film(10, [])])
        let stored = MovieDiscoveryStoredResponse(
            response: MovieDiscoveryResponse(kind: kind, results: [known], generatedAt: date),
            freshness: .fresh, freshUntil: date.addingTimeInterval(10), usableUntil: date.addingTimeInterval(20))
        let cache = stored.value(for: request)
        var row = MovieDiscoveryShelfState(kind: kind, subtitle: nil)
        row.apply(.cached(cache, revalidating: true), at: date)
        #expect(row.shelf.results.isEmpty)
        #expect(row.value?.unfilteredResponse?.results.map(\.id) == [10])
        #expect(row.visible(at: date.addingTimeInterval(11)).shelf.freshness == .stale)
        row.apply(.partial(partial(), message: message), at: date.addingTimeInterval(12))
        row.begin(at: date.addingTimeInterval(13), force: true)
        row.apply(.failed(kind, message: message, fallback: cache), at: date.addingTimeInterval(14))
        #expect(row.phase == .partial && row.shelf.results.map(\.id) == [201])
        #expect(row.value?.unfilteredResponse?.results.map(\.id) == [201])
    }

    @Test func sourceCancellationEndsOnlyTheCurrentAttemptAndPreservesForcedRetry() async throws {
        let source = MovieDiscoveryProgressTestSource(kinds: [kind])
        defer { source.finishAll() }
        let model = Fixture.model(source)
        defer { model.suspend() }
        let first = Task { await Fixture.load(model, force: true) }
        try await dataSafetyEventually("The forced refresh must start.") { source.calls.count == 1 }
        source.send(.cancelled(kind), call: 0)
        source.send(.partial(partial(), message: message), call: 0, finish: true)
        await first.value
        let row = try #require(model.discoveryRows.first)
        #expect(row.phase == .idle && row.wasInterrupted && row.revalidationPending)
        #expect(row.value == nil && row.errorMessage == nil)
        #expect(model.discoveryShelves.isEmpty)
        let resumed = Task { await Fixture.load(model) }
        try await dataSafetyEventually("The interrupted attempt must resume.") { source.calls.count == 2 }
        #expect(source.calls[1].force)
        source.send(.loaded(Fixture.value(kind, id: 30)), call: 1, finish: true)
        await resumed.value
        #expect(model.discoveryRows.first?.phase == .ready)
        #expect(!model.discoveryNeedsRevalidation)
    }
}
