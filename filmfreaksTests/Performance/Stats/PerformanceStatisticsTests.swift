#if DEBUG
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct PerformanceStatisticsTests {
    typealias Fixture = StatsIncrementalTestSupport

    @Test(arguments: [false, true])
    func firstLocalPublicationPrecedesControlledSuccessOrFailure(fails: Bool) async throws {
        let resources = DataSafetyResources(component: "performance-stats")
        defer { try? resources.dispose() }
        var inputs = Fixture.inputs(context: Fixture.context())
        inputs.movies.append(Movie(title: "Ohne Datum", year: "2020", watchedDate: nil))
        let probe = PerformanceStatistics(fails: fails, defaults: resources.defaults,
            context: inputs.context, watchedCount: inputs.movies.count)
        let model = probe.makeModel()
        let pending = TestEventCounter()
        probe.onPending = { pending.increment() }
        model.update(inputs)
        let task = try #require(model.updateTask)
        defer { task.cancel() }
        try await pending.wait()

        #expect(model.debounceNanos == 200_000_000)
        #expect(model.phase(for: inputs) == .available)
        #expect(model.actorsModel.value(for: inputs).phase == .loading)
        #expect(resources.defaults.data(forKey: PersonPopularityStore.storageKey) == nil)
        #expect(model.snapshot(for: inputs).totalRatingsCount == 3)
        #expect(model.snapshot(for: inputs).numericRatingsCount == 2)
        model.update(inputs)
        let values = try await probe.finish()
        #expect(model.updateTask == nil && pending.value == 1)
        #expect(model.actorsModel.value(for: inputs).phase == (fails ? .unavailable : .complete))
        #expect(model.snapshot(for: inputs).overallAverageRating == 7)
        #expect(values["statsMovies"] == 2 && values["optionalCalls"] == 1 && values["optionalPeople"] == 3)
        let local = try #require(values["statsLocalMS"])
        let total = try #require(values["statsOptionalMS"])
        let held = try #require(values["optionalWaitMS"])
        let active = try #require(values["statsOptionalActiveMS"])
        #expect(local >= 0 && held >= 0 && active >= 0 && abs(total - held - active) < 0.000_001)

        let persisted = PersonPopularityStore(defaults: resources.defaults, now: { AppShellUITestClubData.now },
            fetch: { _ in throw CancellationError() })
        #expect(persisted.records.count == 3)
        #expect(persisted.records[1]?.isFailure == fails)
        #expect(persisted.isFreshSuccess(for: 1) == !fails)
    }

    @Test func aCancelledLoadDoesNotKeepTheMeasurementWaiting() async throws {
        let resources = DataSafetyResources(component: "performance-stats-cancel")
        defer { try? resources.dispose() }
        let inputs = Fixture.inputs(context: Fixture.context())
        let probe = PerformanceStatistics(fails: false, defaults: resources.defaults,
            context: inputs.context, watchedCount: inputs.movies.count)
        let pending = TestEventCounter()
        let failed = TestEventCounter()
        probe.onPending = { pending.increment() }
        probe.onError = { _ in failed.increment() }
        let model = probe.makeModel()
        model.update(inputs)
        let task = try #require(model.updateTask)
        defer { task.cancel() }
        try await pending.wait()
        task.cancel()
        try await failed.wait()
        #expect(model.updateTask == nil)
        #expect(model.actorsModel.value(for: inputs).phase == .local)
        #expect(resources.defaults.data(forKey: PersonPopularityStore.storageKey) == nil)
    }

    @Test func anObsoleteActivationCannotBeReportedAsACompletedSample() async throws {
        let resources = DataSafetyResources(component: "performance-stats-stale")
        defer { try? resources.dispose() }
        let inputs = Fixture.inputs(context: Fixture.context())
        let probe = PerformanceStatistics(fails: false, defaults: resources.defaults,
            context: inputs.context, watchedCount: inputs.movies.count)
        let pending = TestEventCounter()
        let failed = TestEventCounter()
        probe.onPending = { pending.increment() }
        probe.onError = { _ in failed.increment() }
        let model = probe.makeModel()
        let invalidations = TestEventCounter()
        model.update(inputs, contextIsCurrent: { invalidations.value == 0 })
        let task = try #require(model.updateTask)
        defer { task.cancel() }
        try await pending.wait()
        invalidations.increment()
        do {
            _ = try await probe.finish()
            Issue.record("Die alte Aktivierung hat eine Messung geliefert.")
        } catch {
            #expect(failed.value == 1)
        }
        await task.value
        #expect(model.snapshot(for: inputs).filteredMovies.isEmpty)
        #expect(resources.defaults.data(forKey: PersonPopularityStore.storageKey) == nil)
    }
}
#endif
