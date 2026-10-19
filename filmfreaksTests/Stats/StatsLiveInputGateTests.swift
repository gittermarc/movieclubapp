import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct StatsLiveInputGateTests {
    typealias Fixture = StatsIncrementalTestSupport
    nonisolated enum Change: CaseIterable, Sendable { case range, location, mode, movies, users, activation }

    @Test(arguments: Change.allCases)
    func aBaseBuildChecksTheFullLiveInputBeforeTheNextViewTask(_ change: Change) async throws {
        let source = StatsPopularityTestSource()
        defer { source.close() }
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let model = StatsViewModel(debounceNanos: 0, snapshotBuilder: { input in
            await gate.wait()
            return Fixture.build(input)
        }, popularityClient: source.client)
        let original = Fixture.inputs(context: Fixture.context())
        var live = original
        model.update(original, contextIsCurrent: { live.context == original.context },
            inputsAreCurrent: { live == original })
        let task = try #require(model.updateTask)
        try await dataSafetyEventually("The basis must still be held when the real inputs change.") { gate.isHolding }
        changeInput(&live, change: change)
        // Deliberately do not call update: this is the interval before SwiftUI's task.
        gate.release()
        await task.value
        #expect(model.snapshotContext == nil)
        #expect(model.snapshot(for: live).filteredMovies.isEmpty)
        #expect(model.phase(for: live) == .calculating)
        #expect(model.actorsModel.value(for: original).actors.isEmpty)
        #expect(source.calls.isEmpty)
    }

    @Test(arguments: Change.allCases)
    func anOptionalResponseAndItsPendingApplyCheckTheSameFullLiveInput(_ change: Change) async throws {
        let source = StatsPopularityTestSource()
        defer { source.close() }
        let model = StatsViewModel(debounceNanos: 0, popularityClient: source.client)
        let original = Fixture.inputs(context: Fixture.context())
        var live = original
        model.update(original, contextIsCurrent: { live.context == original.context },
            inputsAreCurrent: { live == original })
        try await dataSafetyEventually("The correct local result must be visible before the live inputs change.") {
            source.calls.count == 1 && model.snapshot(for: original).overallAverageRating == 7
        }
        let task = try #require(model.updateTask)
        model.actorsModel.setVisibility(true, for: original)
        changeInput(&live, change: change)
        #expect(model.snapshot(for: original).filteredMovies.isEmpty)
        #expect(model.actorsModel.value(for: original).actors.isEmpty)
        source.finish(0, values: [2: 100])
        await task.value
        model.actorsModel.applyPendingOrder(for: original)
        #expect(model.actorsModel.value(for: original).actors.isEmpty)
        #expect(!model.actorsModel.presentation.hasPendingOrder)
        #expect(source.snapshotReads == 1)
        #expect(model.snapshot.actorsByCountRaw.map(\.personId) == [1, 2, 3])
    }

    private func changeInput(_ input: inout StatsViewModel.Inputs, change: Change) {
        switch change {
        case .range: input.selectedRange = .last30
        case .location: input.selectedLocationFilter = "Kino"
        case .mode: input.ratingDisplayMode = .ratingAverage
        case .movies: input.movies.removeLast()
        case .users: input.users[0].name = "Geänderter Name"
        case .activation: input.context = Fixture.context()
        }
    }
}
