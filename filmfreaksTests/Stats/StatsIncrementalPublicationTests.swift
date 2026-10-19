import Foundation
import Combine
import Testing
@testable import filmfreaks

@MainActor
struct StatsIncrementalPublicationTests {
    typealias Fixture = StatsIncrementalTestSupport

    @Test func theRealLocalSnapshotIsUsableBeforeThePopularityLoaderIsReleased() async throws {
        let source = StatsPopularityTestSource()
        defer { source.close() }
        let builds = TestEventCounter()
        let model = StatsViewModel(debounceNanos: 0, snapshotBuilder: { input in
            #expect(!Thread.isMainThread)
            builds.increment()
            return Fixture.build(input)
        }, popularityClient: source.client)
        let inputs = Fixture.inputs(context: Fixture.context())
        #expect(model.phase(for: inputs) == .calculating)
        model.update(inputs)
        try await dataSafetyEventually("Local statistics must publish while popularity is still held.") {
            source.calls.count == 1 && model.phase(for: inputs) == .available
        }
        let task = try #require(model.updateTask)
        let base = model.snapshot(for: inputs)
        #expect(source.calls[0].continuation != nil)
        #expect(base.filteredMovies.count == 2)
        #expect(base.totalRatingsCount == 3 && base.numericRatingsCount == 2)
        #expect(base.overallAverageRating == 7)
        #expect(base.monthTrends.count == 1 && base.monthTrends[0].movieCount == 2)
        #expect(base.userStatsByUserId[Fixture.users[0].id]?.averageRating == 7)
        #expect(model.actorsModel.value(for: inputs).actors.map(\.personId) == [1, 2, 3])
        #expect(model.actorsModel.value(for: inputs).phase == .loading)

        // Observe after the local publication. Optional work must not publish
        // another parent snapshot or invalidate unrelated metric cards.
        let parentChanges = TestEventCounter()
        let observation = model.objectWillChange.sink { parentChanges.increment() }
        defer { observation.cancel() }
        source.finish(0, values: [2: 100, 3: 1_000])
        await task.value
        #expect(model.actorsModel.value(for: inputs).actors.map(\.personId) == [2, 1, 3])
        #expect(model.actorsModel.value(for: inputs).phase == .complete)
        #expect(model.snapshot(for: inputs).filteredMovies == base.filteredMovies)
        #expect(model.snapshot(for: inputs).totalRatingsCount == base.totalRatingsCount)
        #expect(model.snapshot(for: inputs).numericRatingsCount == base.numericRatingsCount)
        #expect(model.snapshot(for: inputs).overallAverageRating == base.overallAverageRating)
        #expect(model.snapshot(for: inputs).monthTrends == base.monthTrends)
        #expect(model.snapshot(for: inputs).userStatsByUserId == base.userStatsByUserId)
        #expect(model.snapshot(for: inputs).actorsByCountRaw == base.actorsByCountRaw)
        #expect(parentChanges.value == 0 && builds.value == 1)
    }

    @Test(arguments: [false, true])
    func optionalFailureKeepsUsableStatisticsWithEmptyOrSeededCache(seeded: Bool) async throws {
        let source = StatsPopularityTestSource()
        if seeded { source.values = [2: 40] }
        defer { source.close() }
        let model = StatsViewModel(debounceNanos: 0, popularityClient: source.client)
        let inputs = Fixture.inputs(context: Fixture.context())
        model.update(inputs)
        try await dataSafetyEventually("The offline fixture must already have its local results.") {
            source.calls.count == 1 && model.snapshot(for: inputs).filteredMovies.count == 2
        }
        let task = try #require(model.updateTask)
        let actors = model.actorsModel.value(for: inputs).actors
        #expect(actors.map(\.personId) == (seeded ? [2, 1, 3] : [1, 2, 3]))
        source.fail(0)
        await task.value
        #expect(model.phase(for: inputs) == .available)
        #expect(model.snapshot(for: inputs).overallAverageRating == 7)
        #expect(model.snapshot(for: inputs).totalRatingsCount == 3)
        #expect(model.actorsModel.value(for: inputs).actors == actors)
        #expect(model.actorsModel.value(for: inputs).phase == .unavailable)
    }

    @Test func emptyFilteredDataIsACompletedLocalResultAndStartsNoPeopleLoad() async throws {
        let source = StatsPopularityTestSource()
        defer { source.close() }
        let model = StatsViewModel(debounceNanos: 0, popularityClient: source.client)
        let inputs = Fixture.inputs(context: Fixture.context(), location: "Unbekannter Ort")
        model.update(inputs)
        let task = try #require(model.updateTask)
        await task.value
        #expect(model.phase(for: inputs) == .empty)
        #expect(model.snapshotContext == inputs.context)
        #expect(model.snapshot(for: inputs).filteredMovies.isEmpty)
        #expect(model.snapshot(for: inputs).availableLocations == ["Kino", "Zuhause"])
        #expect(source.calls.isEmpty)
        #expect(model.actorsModel.value(for: inputs).phase == .local)
    }

    @Test func partiallyAvailablePopularityOnlyChangesTheActorPresentation() async throws {
        let source = StatsPopularityTestSource()
        defer { source.close() }
        let model = StatsViewModel(debounceNanos: 0, popularityClient: source.client)
        let inputs = Fixture.inputs(context: Fixture.context())
        model.update(inputs)
        try await dataSafetyEventually("The local snapshot must be ready before a partial optional result.") { source.calls.count == 1 }
        let task = try #require(model.updateTask)
        let base = model.snapshot(for: inputs)
        source.finish(0, values: [2: 100], outcome: .incomplete)
        await task.value
        #expect(model.actorsModel.value(for: inputs).actors.map(\.personId) == [2, 1, 3])
        #expect(model.actorsModel.value(for: inputs).phase == .unavailable)
        #expect(model.snapshot(for: inputs).filteredMovies == base.filteredMovies)
        #expect(model.snapshot(for: inputs).overallAverageRating == base.overallAverageRating)
        #expect(model.snapshot(for: inputs).totalRatingsCount == base.totalRatingsCount)
        #expect(model.snapshot(for: inputs).monthTrends == base.monthTrends)
        #expect(model.phase(for: inputs) == .available)
    }

    @Test func identicalInputsAreDeduplicatedDuringBuildDuringEnrichmentAndAfterCompletion() async throws {
        let source = StatsPopularityTestSource()
        defer { source.close() }
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let builds = TestEventCounter()
        let model = StatsViewModel(debounceNanos: 0, snapshotBuilder: { input in
            builds.increment()
            await gate.wait()
            return Fixture.build(input)
        }, popularityClient: source.client)
        let inputs = Fixture.inputs(context: Fixture.context())
        model.update(inputs)
        try await dataSafetyEventually("The local builder must reach its controlled gate.") { gate.isHolding }
        for _ in 0..<4 { model.update(inputs) }
        #expect(model.phase(for: inputs) == .calculating)
        #expect(source.calls.isEmpty)
        gate.release()
        try await dataSafetyEventually("Only the one local job may start optional enrichment.") { source.calls.count == 1 }
        let task = try #require(model.updateTask)
        for _ in 0..<4 { model.update(inputs) }
        source.finish(0, values: [2: 50])
        await task.value
        for _ in 0..<4 { model.update(inputs) }
        #expect(builds.value == 1 && source.calls.count == 1)
        #expect(source.snapshotReads == 2)
        #expect(model.snapshot(for: inputs).overallAverageRating == 7)
    }
}
