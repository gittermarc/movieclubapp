#if targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewStoryWindowTests {
    private typealias Club = YearInReviewHistory

    @Test(arguments: [false, true])
    func bothEntriesKeepOneRouteAndReuseTheReportThroughEditing(fromClub: Bool) async throws {
        let fixture = try YearInReviewEntryFixture()
        defer { fixture.cleanup() }
        try await fixture.stores.prepare()
        let shell = fixture.shell
        let context = fixture.stores.movies.ratingWriteContext
        shell.apply(.statistics(.tasteDynamics), context: context)
        let scroll = try #require(shell.statsScrollRequest)
        if fromClub {
            shell.selectedTab = .club
            fixture.submit(try fixture.request())
        } else {
            shell.apply(.statistics(.yearInReview(Club.id(110))), context: context)
        }
        let probe = YearInReviewProfileProbe()
        let opening = try #require(shell.yearInReviewOpening)
        let path = NavigationPath([AppStatisticsDestination.yearInReview(opening.id)])
        let mounted = opening.start(movies: fixture.stores.movies, users: fixture.stores.users,
                                    clock: fixture.clock, work: probe.work())
        let model = try #require(mounted)
        let report = try await model.finishedSnapshot()
        #expect(shell.statsPath == path)
        #expect(model.storyPage == nil && model.perspective == .club)
        shell.request(.settings)
        let pending = try #require(shell.pendingIntent)
        let original = model.generation
        model.startStory(generation: original)
        let first = try #require(model.storyPage)
        #expect(first.scene == .opening && first.perspective == .club)
        #expect(first.year == 2026 && first.filmCount == 5 && first.highlightCount == 10)
        #expect(first.cutoff == YearInReviewViewText.cutoff(report))
        model.sendStory(.next, token: first.token)
        let second = try #require(model.storyPage)
        #expect(second.scene == .highlight && second.token != first.token)
        // The report that used to be mounted no longer owns any buttons or menus.
        model.startStory(generation: original)
        model.openCard(generation: original)
        model.select(year: 2025, generation: original)
        model.select(perspective: .personal, generation: original)
        #expect(model.cardID == nil && model.storyPage == second)
        model.sendStory(.showChapters, token: second.token)
        let chapters = try #require(model.storyPage)
        #expect(chapters.chaptersOpen && shell.statsPath == path)
        model.sendStory(.jump(.finale), token: chapters.token)
        let finale = try #require(model.storyPage)
        #expect(finale.scene == .finale && !finale.chaptersOpen)
        let beforeCard = model.generation
        model.sendStory(.openCard, token: finale.token)
        let card = try #require(model.cardID)
        #expect(model.storyPage == nil)
        #expect(model.cardEditor?.perspective == .club)
        #expect(shell.statsPath == path && shell.presentation == nil)
        model.sendStory(.close, token: finale.token)
        #expect(model.cardID == card)
        model.closeCard(cardID: card)
        let returned = try #require(model.storyPage)
        #expect(returned.scene == .finale && returned.token != finale.token)
        #expect(model.generation != beforeCard)
        model.sendStory(.openCard, token: finale.token)
        #expect(model.cardID == nil)
        model.sendStory(.restart, token: returned.token)
        let restarted = try #require(model.storyPage)
        #expect(restarted.scene == .opening && restarted.token != first.token)
        model.sendStory(.next, token: first.token)
        #expect(model.storyPage == restarted)
        model.sendStory(.allNumbers, token: restarted.token)
        #expect(model.storyPage == nil && model.snapshot == report)
        let request = try #require(model.story.numbersRequest)
        let reportButton = model.story.token
        model.showStoryNumbers(generation: model.generation)
        let nextRequest = try #require(model.story.numbersRequest)
        #expect(nextRequest != request)
        #expect(!model.acceptsReport(generation: model.generation, control: reportButton))
        let direct = try model.openDefaultHistoryCard(.club)
        model.closeCard(cardID: card)
        #expect(model.cardID == direct)
        model.closeCard(cardID: direct)
        #expect(model.storyPage == nil)
        #expect(shell.statsPath == path && shell.yearInReviewOpening === opening)
        #expect(shell.statsScrollRequest == scroll && shell.pendingIntent?.id == pending.id)
        #expect(probe.shared.indexes.value == 1 && probe.shared.reports.value == 1)
        #expect(probe.personal.value == 0)
    }

    @Test func oneWindowCanLeaveAndPopWithoutAddressingTheOtherWindowsEditor() async throws {
        let fixture = try YearInReviewEntryFixture()
        defer { fixture.cleanup() }
        try await fixture.stores.prepare()
        let left = fixture.shell
        let right = AppShellState()
        defer { right.endYearInReview() }
        let context = fixture.stores.movies.ratingWriteContext
        right.activate(context: context)
        let first = try await enter(left, id: Club.id(111), fixture: fixture)
        let second = try await enter(right, id: Club.id(112), fixture: fixture)
        let initial = try #require(first.storyPage)
        let other = try #require(second.storyPage)
        first.sendStory(.next, token: other.token)
        #expect(first.storyPage == initial)
        second.sendStory(.jump(.finale), token: other.token)
        let finale = try #require(second.storyPage)
        second.sendStory(.openCard, token: finale.token)
        let card = try #require(second.cardID)
        first.sendStory(.changePerspective, token: initial.token)
        _ = try await first.finishedSnapshot()
        let mine = try #require(first.storyPage)
        #expect(mine.perspective == .personal)
        first.sendStory(.next, token: mine.token)
        let before = try #require(first.storyPage)
        #expect(before.scene == .highlight)
        left.selectedTab = .movies
        #expect(first.storyPage == nil && second.cardID == card)
        first.sendStory(.close, token: before.token)
        left.presentation = .users
        left.selectedTab = .stats
        #expect(first.storyPage == nil && first.imageAccess == nil)
        left.presentation = nil
        let restored = try #require(first.storyPage)
        #expect(restored.year == before.year && restored.perspective == .personal)
        #expect(restored.scene == .highlight && restored.token != before.token)
        first.sendStory(.next, token: before.token)
        #expect(first.storyPage == restored)
        #expect(left.statsPath.count == 1 && right.statsPath.count == 1)
        left.statsPath.removeLast()
        first.sendStory(.next, token: restored.token)
        #expect(left.yearInReviewOpening == nil && first.storyPage == nil)
        #expect(right.yearInReviewOpening?.model === second && second.cardID == card)
        second.closeCard(cardID: card)
        #expect(second.storyPage?.scene == .finale)
    }

    private func enter(_ shell: AppShellState, id: UUID,
                       fixture: YearInReviewEntryFixture) async throws -> YearInReviewModel {
        shell.apply(.statistics(.yearInReview(id)), context: fixture.stores.movies.ratingWriteContext)
        let opening = try #require(shell.yearInReviewOpening)
        let mounted = opening.start(movies: fixture.stores.movies, users: fixture.stores.users, clock: fixture.clock)
        let model = try #require(mounted)
        _ = try await model.finishedSnapshot()
        model.startStory(generation: model.generation)
        return model
    }
}
#endif
