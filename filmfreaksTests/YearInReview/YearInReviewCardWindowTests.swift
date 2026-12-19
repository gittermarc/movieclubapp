#if targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewCardWindowTests {
    private typealias Club = YearInReviewHistory

    @Test func aNewDayOrZoneRetiresPermissionsEvenWhenReturningToTheOriginalCutoff() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let utc = setup.zone
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let september = try await model.finishedSnapshot()
        try await model.openPersonalYear()
        let first = try model.chooseHistoryCardExtras(.personal)
        setup.now = Club.instant("2026-10-01T00:00:00Z")
        #expect(model.cardEditor == nil)
        model.refreshTime()
        let october = try await model.finishedSnapshot()
        #expect(october.currentMonth == 10 && october.currentDay == 1)
        model.expectRetiredCard(first)
        let second = try model.chooseHistoryCardExtras(.personal)
        setup.zone = try #require(TimeZone(identifier: "Europe/Berlin"))
        #expect(model.cardEditor == nil)
        model.refreshTime()
        let berlin = try await model.finishedSnapshot()
        #expect(berlin.currentDay == october.currentDay)
        #expect(berlin.report.range != october.report.range)
        model.expectRetiredCard(second)
        let third = try model.chooseHistoryCardExtras(.personal)
        setup.now = Club.now
        setup.zone = utc
        model.refreshTime()
        let original = try await model.finishedSnapshot()
        #expect(original == september)
        model.expectRetiredCard(third)
        let fresh = try model.openDefaultHistoryCard(.personal)
        #expect(fresh != first)
    }

    @Test func thePreviousGroupCannotLendTheReactivatedGroupItsCard() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        setup.rig.fixture.persistence.flushPendingWritesForTesting()
        let owner = setup.owner()
        defer { owner.close() }
        owner.start()
        let original = try await owner.finishedSnapshot()
        try await owner.openPersonalYear()
        let previous = try owner.chooseHistoryCardExtras(.personal)
        let movies = setup.movies
        movies.activateGroup(id: "review-b", name: nil, refresh: false)
        setup.users.activate(context: movies.ratingWriteContext)
        movies.activateGroup(id: original.report.scope.context.groupId, name: nil, refresh: false)
        setup.users.activate(context: movies.ratingWriteContext)
        setup.users.selectedUser = Club.a
        await owner.task?.value
        #expect(owner.visiblePhase == .unavailable)
        #expect(!owner.canOpenCard)
        owner.expectRetiredCard(previous)
        let current = setup.owner()
        defer { current.close() }
        current.start()
        let page = try await current.finishedSnapshot()
        #expect(page.report.scope.context != original.report.scope.context)
        try await current.openPersonalYear()
        let next = try current.openDefaultHistoryCard(.personal)
        current.setCardOption(.title, enabled: true, cardID: previous)
        #expect(current.cardID == next)
        #expect(current.cardEditor?.isSelected(.title) == false)
    }

    @Test func leavingStatisticsOrPresentingAnotherTargetKeepsTheYearButDropsTheEditor() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let shell = AppShellState()
        defer { shell.endYearInReview() }
        let model = try await mount(shell, id: Club.id(121), setup: setup)
        let personal = try await model.openPersonalYear()
        let tabAction = model.generation
        let beforeTab = try model.chooseHistoryCardExtras(.personal)
        shell.selectedTab = .movies
        shell.selectedTab = .stats
        model.openCard(generation: tabAction)
        model.expectRetiredCard(beforeTab)
        #expect(model.personal == personal)
        let sheetAction = model.generation
        let beforeSheet = try model.chooseHistoryCardExtras(.personal)
        shell.presentation = .users
        shell.presentation = nil
        model.openCard(generation: sheetAction)
        model.expectRetiredCard(beforeSheet)
        #expect(shell.yearInReviewOpening?.model === model)
        #expect(model.personal == personal)
        #expect(model.perspective == .personal)
        _ = try model.openDefaultHistoryCard(.personal)
    }

    @Test func replacementAndPopDiscardOnlyTheCardOwnedByThatWindow() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let left = AppShellState()
        let right = AppShellState()
        defer {
            left.endYearInReview()
            right.endYearInReview()
        }
        let first = try await mount(left, id: Club.id(121), setup: setup)
        let second = try await mount(right, id: Club.id(122), setup: setup)
        let previous = try first.chooseHistoryCardExtras(.club)
        let other = try second.openDefaultHistoryCard(.club)
        second.setCardOption(.title, enabled: true, cardID: previous)
        #expect(second.cardEditor?.isSelected(.title) == false)
        second.setCardOption(.average, enabled: true, cardID: other)
        let replacement = try await mount(left, id: Club.id(123), setup: setup)
        first.expectRetiredCard(previous)
        first.openCard(generation: first.generation)
        #expect(first.cardEditor == nil)
        let newSession = try replacement.chooseHistoryCardExtras(.club)
        left.statsPath.removeLast()
        replacement.expectRetiredCard(newSession)
        #expect(left.yearInReviewOpening == nil)
        #expect(right.yearInReviewOpening?.model === second)
        #expect(second.cardID == other)
        #expect(second.cardEditor?.isSelected(.average) == true)
        #expect(second.cardEditor?.isSelected(.title) == false)
    }

    private func mount(
        _ shell: AppShellState, id: UUID, setup: YearInReviewModelSetup
    ) async throws -> YearInReviewModel {
        let context = setup.movies.ratingWriteContext
        shell.activate(context: context)
        shell.apply(.statistics(.yearInReview(id)), context: context)
        let opening = try #require(shell.yearInReviewOpening)
        let clock = YearInReviewClock {
            YearInReviewMoment(now: setup.now, timeZone: setup.zone, locale: Locale(identifier: "de_DE"))
        }
        let mounted = opening.start(movies: setup.movies, users: setup.users, clock: clock)
        let model = try #require(mounted)
        _ = try await model.finishedSnapshot()
        return model
    }
}
#endif
