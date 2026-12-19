#if targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewNavigationTests {
    private typealias Club = YearInReviewHistory

    @Test func aReviewIsAPathElementAndLeavesTheLastStatisticsScrollRequestAlone() throws {
        let context = StatsIncrementalTestSupport.context()
        let shell = AppShellState()
        shell.activate(context: context)
        shell.apply(.statistics(.tasteDynamics), context: context)
        let previous = try #require(shell.statsScrollRequest)
        var state = StatsPresentationState()
        state.receive(previous, in: context)
        state.didScroll(previous, in: context)
        state.expandedSections.insert(.members)
        let target = AppStatisticsDestination.yearInReview(Club.id(110))
        shell.request(.statistics(target))
        let command = try #require(shell.pendingIntent)
        shell.acknowledge(commandID: command.id)
        #expect(shell.apply(command.intent, context: command.context))
        #expect(shell.selectedTab == .stats)
        #expect(shell.statsPath == NavigationPath([target]))
        #expect(shell.yearInReviewOpening?.id == Club.id(110))
        #expect(shell.yearInReviewOpening?.model == nil)
        #expect(StatsPresentationSection.required(for: target) == nil)
        let request = AppStatisticsScrollRequest(target: target, context: context)
        let received = state.receive(request, in: context)
        #expect(!received)
        #expect(state.scrollTarget(for: request, in: context, localSnapshotIsReady: true) == nil)
        shell.statsPath.removeLast()
        #expect(shell.yearInReviewOpening == nil)
        #expect(shell.statsScrollRequest == previous)
        #expect(state.lastAppliedScrollRequestID == previous.id)
        #expect(state.expandedSections == [.taste, .members])
        #expect(StatsView().onNavigate == nil)
    }

    @Test func remountUsesTheSameChoiceButBackAndReopeningStartFresh() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let shell = AppShellState()
        let context = setup.movies.ratingWriteContext
        let clock = localClock(setup)
        let probe = YearInReviewBuildProbe()
        shell.activate(context: context)
        defer { shell.endYearInReview() }
        shell.apply(.statistics(.yearInReview(Club.id(110))), context: context)
        let opening = try #require(shell.yearInReviewOpening)
        #expect(probe.indexes.value == 0)
        let first = try #require(opening.start(movies: setup.movies, users: setup.users,
                                               clock: clock, work: probe.work()))
        let before = try await first.finishedSnapshot()
        #expect(before.report.year == 2026)
        first.select(year: 2025, generation: first.generation)
        let selected = try await first.finishedSnapshot()
        #expect(selected.report.year == 2025)
        shell.selectedTab = .movies
        shell.selectedTab = .stats
        let same = shell.yearInReviewOpening?.start(movies: setup.movies, users: setup.users, clock: clock)
        #expect(same === first)
        #expect(same?.snapshot == selected)
        #expect(probe.indexes.value == 1)
        #expect(probe.reports.value == 2)
        shell.statsPath.removeLast()
        #expect(first.snapshot == nil)
        let expired = opening.start(movies: setup.movies, users: setup.users, clock: clock)
        #expect(expired == nil)
        shell.apply(.statistics(.yearInReview(Club.id(111))), context: context)
        let fresh = try #require(shell.yearInReviewOpening)
        let next = try #require(fresh.start(movies: setup.movies, users: setup.users, clock: clock))
        let current = try await next.finishedSnapshot()
        #expect(current == before)
        shell.endYearInReview()
        #expect(next.snapshot == nil)
        #expect(shell.statsPath.isEmpty)
    }

    @Test func replacementRetiresTheOldJobBeforeItsUncooperativeReportReturns() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let shell = AppShellState()
        let context = setup.movies.ratingWriteContext
        shell.activate(context: context)
        defer { shell.endYearInReview() }
        let clock = localClock(setup)
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let work = YearInReviewBuildProbe().work(holdReport: gate)
        shell.apply(.statistics(.yearInReview(Club.id(110))), context: context)
        let old = try #require(shell.yearInReviewOpening)
        let model = try #require(old.start(movies: setup.movies, users: setup.users, clock: clock, work: work))
        let pending = try #require(model.task)
        try await dataSafetyEventually("Die alte Auswertung muss noch warten.") { gate.isHolding }
        shell.apply(.statistics(.yearInReview(Club.id(111))), context: context)
        #expect(old.model == nil)
        #expect(model.visiblePhase == .unavailable)
        let next = try #require(shell.yearInReviewOpening)
        let fresh = try #require(next.start(movies: setup.movies, users: setup.users, clock: clock))
        let result = try await fresh.finishedSnapshot()
        gate.release()
        await pending.value
        #expect(model.snapshot == nil)
        #expect(fresh.snapshot == result)
        shell.apply(.statistics(.goals), context: context)
        #expect(fresh.snapshot == nil)
        #expect(shell.yearInReviewOpening == nil)
        #expect(shell.statsPath == NavigationPath([AppStatisticsDestination.goals]))
    }

    @Test func returningToAGroupRejectsBothItsFormerOpeningAndItsDelayedCommand() throws {
        let shell = AppShellState()
        let a = StatsIncrementalTestSupport.context("A")
        shell.activate(context: a)
        shell.apply(.statistics(.yearInReview(Club.id(110))), context: a)
        shell.request(.statistics(.yearInReview(Club.id(111))))
        let pending = try #require(shell.pendingIntent)
        shell.activate(context: StatsIncrementalTestSupport.context("B"))
        shell.activate(context: StatsIncrementalTestSupport.context("A"))
        #expect(!shell.apply(pending.intent, context: pending.context))
        #expect(shell.yearInReviewOpening == nil)
        #expect(shell.statsPath.isEmpty)
        #expect(shell.pendingIntent == nil)
    }

    private func localClock(_ setup: YearInReviewModelSetup) -> YearInReviewClock {
        YearInReviewClock {
            YearInReviewMoment(now: setup.now, timeZone: setup.zone, locale: Locale(identifier: "de_DE"))
        }
    }
}
#endif
