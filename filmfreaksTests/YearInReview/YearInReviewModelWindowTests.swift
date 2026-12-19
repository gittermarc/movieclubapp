#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewModelWindowTests {
    private typealias Club = YearInReviewHistory

    @Test func ownersSharePublicationsButKeepTheirOwnYearsAndReusableIndex() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let first = YearInReviewBuildProbe()
        let second = YearInReviewBuildProbe()
        let left = setup.owner(work: first.work())
        let right = setup.owner(work: second.work())
        defer { left.close(); right.close() }
        #expect(left.task == nil)
        #expect(first.indexes.value == 0)
        left.start()
        let initial = try await left.finishedSnapshot()
        #expect(initial.report.totals.average == 8.625)
        #expect(initial.filmTitles[Club.id(13)] == "Flut")
        #expect(second.indexes.value == 0)
        right.start()
        let other = try await right.finishedSnapshot()
        #expect(other == initial)
        left.select(year: 2025)
        let chosen = try await left.finishedSnapshot()
        #expect(chosen.report.year == 2025)
        #expect(chosen.report.totals.filmCount == 4)
        #expect(right.snapshot == initial)
        left.start()
        left.select(year: 2024)
        setup.users.selectedUser = Club.b
        let returned = try await left.finishedSnapshot()
        #expect(returned == chosen)
        #expect(first.indexes.value == 1)
        #expect(first.reports.value == 2)
        #expect(second.indexes.value == 1)
        #expect(second.reports.value == 1)

        setup.movies.movies.removeAll { $0.id == Club.id(24) || $0.id == Club.id(13) }
        #expect(left.snapshot == nil)
        #expect(right.snapshot == nil)
        let changedLeft = try await left.finishedSnapshot()
        let changedRight = try await right.finishedSnapshot()
        #expect(changedLeft.report.year == 2025)
        #expect(changedLeft.report.totals.filmCount == 3)
        #expect(changedRight.report.year == 2026)
        #expect(changedRight.report.totals.filmCount == 4)
        #expect(first.indexes.value == 2)
        #expect(first.reports.value == 3)
        #expect(second.indexes.value == 2)
        #expect(second.reports.value == 2)
    }

    @Test func aClosedOwnerCannotPublishOrRestartEvenAfterAnIgnoredCancellation() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let probe = YearInReviewBuildProbe()
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let model = setup.owner(work: probe.work(holdReport: gate))
        defer { model.close() }
        model.start()
        let old = try #require(model.task)
        try await dataSafetyEventually("The window must close before the held report returns.") { gate.isHolding }
        #expect(model.visiblePhase == .loading)
        model.close()
        #expect(model.snapshot == nil)
        gate.release()
        await old.value
        setup.users.users = [Club.c]
        model.start()
        model.select(year: 2025)
        model.refreshTime()
        model.retry()
        await model.task?.value
        #expect(model.snapshot == nil)
        #expect(probe.indexes.value == 1)
        #expect(probe.reports.value == 1)
    }

    @Test func theYearDoesNotWaitForDashboardPeopleOrRequestThemAgain() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let probe = YearInReviewBuildProbe()
        let model = setup.owner(work: probe.work())
        defer { model.close() }
        let source = StatsPopularityTestSource()
        defer { source.close() }
        let dashboard = StatsViewModel(debounceNanos: 0, snapshotBuilder: { input in
            await MainActor.run {
                var base = StatsSnapshot.empty
                base.filteredMovies = Array(input.movies.prefix(1))
                base.actorsByCountRaw = [ActorEntry(personId: 7, name: "Alex", count: 1)]
                return base
            }
        }, popularityClient: source.client)
        let inputs = StatsViewModel.Inputs(movies: setup.movies.movies, users: setup.users.users,
            ratingDisplayMode: .ratingAverage, selectedRange: .last30, selectedLocationFilter: "Kino",
            context: setup.movies.ratingWriteContext)
        dashboard.update(inputs)
        try await dataSafetyEventually("Hold the optional person response after local dashboard publication.") {
            source.calls.count == 1 && dashboard.phase(for: inputs) == .available
        }
        let pending = try #require(dashboard.updateTask)
        #expect(probe.indexes.value == 0)
        model.start()
        try await dataSafetyEventually("The year must publish independently of the held people request.") {
            model.snapshot != nil
        }
        let year = try await model.finishedSnapshot()
        #expect(year.report.totals.filmCount == 5)
        #expect(year.report.totals.average == 8.625)
        #expect(source.snapshotReads == 1)
        #expect(source.calls.count == 1)
        #expect(source.calls.first?.continuation != nil)
        #expect(dashboard.actorsModel.value(for: inputs).phase == .loading)
        source.finish(0, values: [7: 100])
        await pending.value
        #expect(model.snapshot == year)
        #expect(dashboard.actorsModel.value(for: inputs).phase == .complete)
        #expect(source.calls.count == 1)
        #expect(probe.indexes.value == 1)
        #expect(probe.reports.value == 1)
    }
}
#endif
