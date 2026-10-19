import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct StatsActorInteractionTests {
    typealias Fixture = StatsIncrementalTestSupport
    nonisolated enum Protection: CaseIterable, Equatable, Sendable { case visible, expanded, personSheet }

    @Test(arguments: Protection.allCases)
    func optionalRankingWaitsUntilTheExistingListIsNoLongerBeingUsed(_ protection: Protection) async throws {
        let source = StatsPopularityTestSource()
        defer { source.close() }
        let model = StatsViewModel(debounceNanos: 0, popularityClient: source.client)
        let input = Fixture.inputs(context: Fixture.context())
        model.update(input)
        try await dataSafetyEventually("Local rows must exist before interaction protection is enabled.") { source.calls.count == 1 }
        let task = try #require(model.updateTask)
        model.actorsModel.setVisibility(protection == .visible, for: input)
        model.actorsModel.setInteraction(expanded: protection == .expanded,
            showingDetails: protection == .personSheet, for: input)
        source.finish(0, values: [2: 100])
        await task.value
        let pending = model.actorsModel.value(for: input)
        #expect(pending.hasPendingOrder)
        #expect(pending.actors.map(\.personId) == [1, 2, 3])
        #expect(model.snapshot(for: input).overallAverageRating == 7)
        model.actorsModel.setVisibility(false, for: input)
        if protection != .visible { #expect(model.actorsModel.value(for: input).hasPendingOrder) }
        model.actorsModel.setInteraction(expanded: false, showingDetails: false, for: input)
        #expect(model.actorsModel.value(for: input).actors.map(\.personId) == [2, 1, 3])
        #expect(!model.actorsModel.value(for: input).hasPendingOrder)
    }

    @Test func anExplicitActionAppliesOneCompletedOrderWithoutRebuildingTheStatistics() async throws {
        let source = StatsPopularityTestSource()
        defer { source.close() }
        let builds = TestEventCounter()
        let model = StatsViewModel(debounceNanos: 0, snapshotBuilder: { input in
            builds.increment()
            return Fixture.build(input)
        }, popularityClient: source.client)
        let input = Fixture.inputs(context: Fixture.context())
        model.update(input)
        try await dataSafetyEventually("Local rows must be available before the controlled completion.") { source.calls.count == 1 }
        let task = try #require(model.updateTask)
        model.actorsModel.setVisibility(true, for: input)
        source.finish(0, values: [2: 100])
        await task.value
        #expect(model.actorsModel.value(for: input).hasPendingOrder)
        model.actorsModel.applyPendingOrder(for: input)
        #expect(model.actorsModel.value(for: input).actors.map(\.personId) == [2, 1, 3])
        #expect(!model.actorsModel.value(for: input).hasPendingOrder)
        model.actorsModel.applyPendingOrder(for: input)
        #expect(builds.value == 1 && source.calls.count == 1)
        #expect(model.snapshot(for: input).filteredMovies.count == 2)
        #expect(model.snapshot(for: input).overallAverageRating == 7)
    }

    @Test func anOldPendingOrderCannotBeAppliedAfterAFilterChange() async throws {
        let source = StatsPopularityTestSource()
        defer { source.close() }
        let model = StatsViewModel(debounceNanos: 0, popularityClient: source.client)
        let input = Fixture.inputs(context: Fixture.context())
        model.update(input)
        try await dataSafetyEventually("The first input must reach its optional loader.") { source.calls.count == 1 }
        let first = try #require(model.updateTask)
        model.actorsModel.setVisibility(true, for: input)
        source.finish(0, values: [2: 100])
        await first.value
        #expect(model.actorsModel.value(for: input).hasPendingOrder)
        var next = input
        next.selectedLocationFilter = "Kino"
        model.update(next)
        model.actorsModel.applyPendingOrder(for: input)
        #expect(model.actorsModel.value(for: next).actors.isEmpty)
        try await dataSafetyEventually("Only the new filter may publish local rows.") { source.calls.count == 2 }
        let second = try #require(model.updateTask)
        #expect(model.snapshot(for: next).filteredMovies.count == 1)
        #expect(!model.actorsModel.value(for: next).hasPendingOrder)
        source.finish(1, values: [1: 50, 2: 10])
        await second.value
        model.actorsModel.applyPendingOrder(for: input)
        #expect(model.snapshot(for: next).overallAverageRating == 8)
        #expect(model.actorsModel.value(for: input).actors.isEmpty)
    }
}
