#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewPreviewWindowTests {
    private typealias Club = YearInReviewHistory

    @Test func poppingOneWindowCancelsItsDrawingWithoutTouchingTheOtherWindowsReadyImage() async throws {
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
        let club = try first.chooseHistoryCardExtras(.club)
        try await second.openPersonalYear()
        let mine = try second.openDefaultHistoryCard(.personal)
        let probe = YearInReviewPreviewProbe()
        defer { probe.gate.release() }
        let held = try await probe.holdFirst(in: first, cardID: club)
        second.requestPreview(cardID: club)
        second.expectIdlePreview()
        let personal = try await second.generateTestPreview(cardID: mine)
        #expect(personal.text.contains("Filme mit meinem Beitrag · 4"))
        #expect(!personal.text.contains("Flut"))
        second.discardPreview(cardID: club)
        #expect(second.cardPreview.result === personal)
        left.statsPath.removeLast()
        #expect(held.isCancelled)
        probe.gate.release()
        await held.value
        first.expectIdlePreview()
        #expect(left.yearInReviewOpening == nil)
        #expect(right.yearInReviewOpening?.model === second)
        #expect(second.cardPreview.result === personal)
        right.selectedTab = .movies
        right.selectedTab = .stats
        second.expectIdlePreview()
        second.expectRetiredCard(mine)
        #expect(second.perspective == .personal)
    }

    @Test func readingAfterMidnightPermanentlyRetiresTheReadyImageBeforeRefresh() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let before = try await model.finishedSnapshot()
        let token = try model.chooseHistoryCardExtras(.club)
        _ = try await model.generateTestPreview(cardID: token)
        let original = setup.now
        setup.now = Club.instant("2026-10-01T00:00:00Z")
        model.expectIdlePreview()
        setup.now = original
        #expect(model.snapshot == before)
        model.expectRetiredCard(token)
        _ = try model.openDefaultHistoryCard(.club)
        model.expectIdlePreview()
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
