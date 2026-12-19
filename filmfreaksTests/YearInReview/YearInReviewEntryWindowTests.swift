#if targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewEntryWindowTests {
    private typealias Club = YearInReviewHistory

    @Test func explicitClubEntryReplacesThePersonalYearInOnlyItsOwnWindow() async throws {
        let fixture = try YearInReviewEntryFixture()
        defer { fixture.cleanup() }
        try await fixture.stores.prepare()
        let left = fixture.shell
        let right = AppShellState()
        defer { right.endYearInReview() }
        let context = fixture.stores.movies.ratingWriteContext
        right.activate(context: context)
        left.apply(.statistics(.tasteDynamics), context: context)
        let scroll = try #require(left.statsScrollRequest)
        var dashboard = StatsPresentationState()
        dashboard.receive(scroll, in: context)
        dashboard.setTasteAnchorMounted(true, in: context)
        dashboard.didScroll(scroll, in: context)
        dashboard.expandedSections.insert(.members)

        let first = try await enterStatistics(left, fixture: fixture, id: Club.id(115))
        let second = try await enterStatistics(right, fixture: fixture, id: Club.id(116))
        first.select(year: 2024, generation: first.generation)
        second.select(year: 2025, generation: second.generation)
        _ = try await first.finishedSnapshot()
        _ = try await second.finishedSnapshot()
        let firstPage = try await first.openPersonalYear()
        let secondPage = try await second.openPersonalYear()
        #expect(firstPage.comparison?.selected.year == 2024)
        #expect(firstPage.comparison?.previous.year == 2023)
        #expect(firstPage.comparison?.selected.filmCount == 1)
        #expect(secondPage.comparison?.selected.year == 2025)
        #expect(secondPage.comparison?.previous.year == 2024)
        #expect(secondPage.comparison?.selected.filmCount == 4)

        let old = try #require(left.yearInReviewOpening)
        left.selectedTab = .club
        left.selectedTab = .stats
        let restored = old.start(movies: fixture.stores.movies, users: fixture.stores.users, clock: fixture.clock)
        #expect(restored === first)
        #expect(restored?.personal == firstPage)
        left.selectedTab = .club
        fixture.submit(try fixture.request())
        let fresh = try #require(left.yearInReviewOpening)
        #expect(fresh !== old)
        #expect(fresh.id != old.id)
        #expect(old.model == nil)
        #expect(first.personal == nil)
        #expect(left.selectedTab == .stats)
        #expect(left.statsPath == NavigationPath([AppStatisticsDestination.yearInReview(fresh.id)]))
        let current = try await start(fresh, fixture: fixture)
        #expect(current.perspective == .club)
        #expect(current.snapshot?.report.year == 2026)
        #expect(current.snapshot?.comparison?.selected.scoreSum == 69)
        #expect(current.snapshot?.comparison?.previous.scoreSum == 42)
        #expect(current.personal == nil)
        #expect(right.yearInReviewOpening?.model === second)
        #expect(second.personal == secondPage)
        #expect(fixture.stores.users.selectedUser?.id == Club.a.id)
        #expect(left.statsScrollRequest == scroll)
        #expect(dashboard.lastAppliedScrollRequestID == scroll.id)
        #expect(dashboard.expandedSections == [.taste, .members])
        #expect(dashboard.pendingScrollRequest == nil)

        left.apply(.statistics(.overview), context: context)
        let nextScroll = try #require(left.statsScrollRequest)
        #expect(nextScroll.target == .overview)
        #expect(nextScroll.id != scroll.id)
        #expect(current.snapshot == nil)
        #expect(left.statsPath.isEmpty)
        #expect(second.personal == secondPage)
    }

    @Test func midnightAndAZoneChangeReplaceBothComparisonsWithoutMixingDays() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let date = Club.instant("2025-10-01T10:00:00Z")
        var film = Club.film(41, "Oktober", date, [Club.row(91, Club.a, 9)])
        film.groupId = setup.movies.currentGroupId
        setup.movies.movies.append(film)
        setup.now = Club.instant("2026-09-30T21:59:59Z")
        setup.zone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let first = try await model.openPersonalYear()
        // Strand was watched at 23:59:59 UTC, already October 1 in Berlin.
        #expect(first.comparison?.previous.filmCount == 2)
        #expect(model.snapshot?.comparison?.previous.filmCount == 2)
        #expect(first.comparison?.averageDifference == nil)
        #expect(model.snapshot?.comparison?.previous.scoreSum == 28)
        setup.now = Club.instant("2026-09-30T22:00:00Z")
        #expect(model.personal == nil)
        #expect(model.snapshot == nil)
        model.refreshTime()
        let october = try await model.finishedSnapshot()
        #expect(october.comparison?.previous.filmCount == 4)
        #expect(october.comparison?.previous.scoreSum == 51)
        #expect(model.personal?.comparison?.previous.scoreSum == 30)
        #expect(model.personal?.comparison?.previous.lastDay == 1)
        #expect(model.personal?.comparison?.previous.lastMonth == 10)
        setup.zone = try #require(TimeZone(secondsFromGMT: 0))
        #expect(model.personal == nil)
        model.refreshTime()
        let utc = try await model.finishedSnapshot()
        #expect(utc.comparison?.previous.filmCount == 3)
        #expect(utc.comparison?.previous.scoreSum == 42)
        #expect(model.personal?.comparison?.previous.scoreSum == 21)
        #expect(model.personal?.comparison?.previous.lastMonth == 9)
        #expect(model.personal?.comparison?.selected.range == utc.report.range)
    }

    private func enterStatistics(
        _ shell: AppShellState, fixture: YearInReviewEntryFixture, id: UUID
    ) async throws -> YearInReviewModel {
        shell.request(.statistics(.yearInReview(id)))
        let command = try #require(shell.pendingIntent)
        shell.acknowledge(commandID: command.id)
        let accepted = shell.apply(command.intent, context: command.context)
        try #require(accepted)
        let opening = try #require(shell.yearInReviewOpening)
        return try await start(opening, fixture: fixture)
    }

    private func start(
        _ opening: YearInReviewOpening, fixture: YearInReviewEntryFixture
    ) async throws -> YearInReviewModel {
        let mounted = opening.start(movies: fixture.stores.movies, users: fixture.stores.users, clock: fixture.clock)
        let model = try #require(mounted)
        _ = try await model.finishedSnapshot()
        return model
    }
}
#endif
