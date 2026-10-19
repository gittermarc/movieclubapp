import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct StatsIncrementalRaceTests {
    typealias Fixture = StatsIncrementalTestSupport

    @Test func anOldSlowBaseCannotPublishOrClearTheNewOptionalLoadingFlag() async throws {
        let source = StatsPopularityTestSource()
        defer { source.close() }
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let model = StatsViewModel(debounceNanos: 0, snapshotBuilder: { input in
            if input.selectedLocationFilter == nil { await gate.wait() }
            return Fixture.build(input)
        }, popularityClient: source.client)
        let initial = Fixture.inputs(context: Fixture.context())
        model.update(initial)
        let old = try #require(model.updateTask)
        try await dataSafetyEventually("The older base must still be held when the filter changes.") { gate.isHolding }
        var latest = initial
        latest.selectedLocationFilter = "Kino"
        model.update(latest)
        try await dataSafetyEventually("The new filter must publish before the old builder finishes.") {
            model.snapshot(for: latest).filteredMovies.count == 1 && source.calls.count == 1
        }
        let current = try #require(model.updateTask)
        gate.release()
        await old.value
        #expect(model.snapshot(for: latest).overallAverageRating == 8)
        #expect(model.snapshot(for: initial).filteredMovies.isEmpty)
        #expect(model.actorsModel.value(for: latest).phase == .loading)
        #expect(source.calls.count == 1)
        source.finish(0, values: [2: 100])
        await current.value
        #expect(model.actorsModel.value(for: latest).phase == .complete)
    }

    @Test(arguments: [false, true])
    func sameContextFilterABARejectsOldPopularityAndOldCleanup(latestFinishesFirst: Bool) async throws {
        let source = StatsPopularityTestSource()
        defer { source.close() }
        let model = StatsViewModel(debounceNanos: 0, popularityClient: source.client)
        let initial = Fixture.inputs(context: Fixture.context())
        model.update(initial)
        try await dataSafetyEventually("A must publish its base while its popularity waits.") { source.calls.count == 1 }
        let old = try #require(model.updateTask)
        var middle = initial
        middle.selectedLocationFilter = "Kino"
        model.update(middle)
        try await dataSafetyEventually("B must start its own optional response.") { source.calls.count == 2 }
        let obsolete = try #require(model.updateTask)
        model.update(initial)
        try await dataSafetyEventually("The second A must publish a new local generation.") { source.calls.count == 3 }
        let current = try #require(model.updateTask)
        #expect(model.snapshot(for: initial).filteredMovies.count == 2)
        if latestFinishesFirst {
            source.finish(2, values: [1: 1, 2: 100, 3: 0])
            await current.value
        }
        source.finish(0, values: [1: 999])
        source.fail(1)
        await old.value
        await obsolete.value
        #expect(model.snapshot(for: initial).overallAverageRating == 7)
        #expect(model.actorsModel.value(for: middle).actors.isEmpty)
        if latestFinishesFirst {
            #expect(model.actorsModel.value(for: initial).actors.map(\.personId) == [2, 1, 3])
            #expect(model.actorsModel.value(for: initial).popularity[1] == 1)
        } else {
            #expect(model.actorsModel.value(for: initial).phase == .loading)
            #expect(model.actorsModel.value(for: initial).actors.map(\.personId) == [1, 2, 3])
            #expect(source.snapshotReads == 3)
            source.finish(2, values: [1: 1, 2: 100, 3: 0])
            await current.value
        }
        #expect(model.actorsModel.value(for: initial).actors.map(\.personId) == [2, 1, 3])
        #expect(model.actorsModel.value(for: initial).phase == .complete)
    }

    @Test func anActualMovieStoreReactivationCannotAdoptTheFirstAPopularityResponse() async throws {
        try await withIsolatedMovieStore { store in
            store.activateGroup(id: "stats-local-a", name: "A", refresh: false)
            let firstA = store.ratingWriteContext
            let source = StatsPopularityTestSource()
            defer { source.close() }
            let model = StatsViewModel(debounceNanos: 0, popularityClient: source.client)
            let initial = Fixture.inputs(context: firstA)
            model.update(initial, contextIsCurrent: { store.ratingWriteContext == firstA })
            try await dataSafetyEventually("The first actual A activation must have local data and a held optional load.") { source.calls.count == 1 }
            let old = try #require(model.updateTask)
            store.activateGroup(id: "stats-local-b", name: "B", refresh: false)
            store.activateGroup(id: "stats-local-a", name: "A", refresh: false)
            let nextA = store.ratingWriteContext
            #expect(firstA.groupId == nextA.groupId && firstA.activationID != nextA.activationID)
            #expect(model.snapshot(for: firstA).filteredMovies.isEmpty)
            #expect(model.actorsModel.value(for: initial).actors.isEmpty)
            let latest = Fixture.inputs(context: nextA)
            model.update(latest, contextIsCurrent: { store.ratingWriteContext == nextA })
            try await dataSafetyEventually("Reactivated A must have its own guarded optional request.") { source.calls.count == 2 }
            let current = try #require(model.updateTask)
            source.finish(0, values: [1: 999])
            await old.value
            #expect(model.actorsModel.value(for: latest).phase == .loading)
            #expect(model.snapshotContext == nextA)
            source.finish(1, values: [1: 1, 2: 100, 3: 0])
            await current.value
            #expect(model.actorsModel.value(for: latest).actors.map(\.personId) == [2, 1, 3])
            #expect(model.snapshot(for: firstA).filteredMovies.isEmpty)
        }
    }
}
