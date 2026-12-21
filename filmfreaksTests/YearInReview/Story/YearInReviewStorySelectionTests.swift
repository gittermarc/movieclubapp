#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewStorySelectionTests {
    private typealias Club = YearInReviewHistory

    @Test func switchingPerspectivesAndYearsStartsAtTheFirstAdmittedScene() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let probe = YearInReviewProfileProbe()
        let model = setup.owner(work: probe.work())
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        model.startStory(generation: model.generation)
        let club = try #require(model.storyPage)
        #expect(club.canChangePerspective && probe.personal.value == 0)
        model.sendStory(.next, token: club.token)
        let middle = try #require(model.storyPage)
        model.sendStory(.changePerspective, token: middle.token)
        #expect(model.storyPage == nil && model.personal == nil)
        _ = try await model.finishedSnapshot()
        let mine = try #require(model.storyPage)
        #expect(mine.scene == .opening && mine.perspective == .personal)
        // The text-only contribution counts as a film, never as a numeric rating.
        #expect(mine.filmCount == 4 && mine.highlightCount == 3)
        model.sendStory(.jump(.finale), token: mine.token)
        let previous = try #require(model.storyPage)
        model.sendStory(.openCard, token: previous.token)
        let ownCard = try #require(model.cardID)
        #expect(model.cardEditor?.perspective == .personal && model.cardEditor?.filmCount == 4)
        model.closeCard(cardID: ownCard)
        #expect(model.storyPage?.scene == .finale)
        model.select(year: 2025, generation: model.generation)
        #expect(model.storyPage == nil)
        _ = try await model.finishedSnapshot()
        let earlier = try #require(model.storyPage)
        #expect(earlier.year == 2025 && earlier.scene == .opening && earlier.perspective == .personal)
        #expect(earlier.filmCount == 4 && earlier.highlightCount == 4)
        model.sendStory(.openCard, token: previous.token)
        #expect(model.cardID == nil)
        model.sendStory(.changePerspective, token: earlier.token)
        let returned = try #require(model.storyPage)
        #expect(returned.year == 2025 && returned.scene == .opening && returned.perspective == .club)
        #expect(returned.filmCount == 4 && returned.highlightCount == 7)
        model.sendStory(.close, token: returned.token)
        #expect(model.storyPage == nil && model.snapshot?.report.year == 2025)
        model.select(year: 2026, generation: model.generation)
        _ = try await model.finishedSnapshot()
        #expect(model.storyPage == nil)
        model.startStory(generation: model.generation)
        let again = try #require(model.storyPage)
        model.sendStory(.next, token: club.token)
        #expect(again.scene == .opening && again.year == 2026 && model.storyPage == again)
        #expect(probe.shared.indexes.value == 1 && probe.shared.reports.value == 3)
        #expect(probe.personal.value == 2)
    }

    @Test func anEmptyYearAndMissingProfileNeverBorrowAnotherReport() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = nil
        var unseen = Club.film(41, "Archiv", Club.instant("2025-03-02T12:00:00Z"))
        unseen.groupId = setup.movies.currentGroupId
        setup.movies.movies = [unseen]
        let probe = YearInReviewProfileProbe()
        let model = setup.owner(work: probe.work())
        defer { model.close() }
        model.start()
        let empty = try await model.finishedSnapshot()
        #expect(empty.report.totals.filmCount == 0 && empty.years == [2026, 2025])
        model.startStory(generation: model.generation)
        #expect(model.storyPage == nil && !model.canOpenCard)
        model.select(year: 2025, generation: model.generation)
        _ = try await model.finishedSnapshot()
        model.startStory(generation: model.generation)
        let archive = try #require(model.storyPage)
        #expect(archive.filmCount == 1 && !archive.canChangePerspective)
        #expect(archive.scenes == [.opening, .calendar, .finale])
        model.sendStory(.changePerspective, token: archive.token)
        #expect(model.perspective == .club && probe.personal.value == 0)
        let current = try #require(model.storyPage)
        model.sendStory(.next, token: current.token)
        let calendar = try #require(model.storyPage)
        #expect(calendar.scene == .calendar && calendar.reel.months == [3])
        #expect(calendar.highlightCount == 0 && calendar.reel.films.map(\.title) == ["Archiv"])
        model.sendStory(.next, token: calendar.token)
        #expect(model.storyPage?.scene == .finale)
        setup.users.selectedUser = Club.a
        _ = try await model.finishedSnapshot()
        model.startStory(generation: model.generation)
        let valid = try #require(model.storyPage)
        #expect(valid.canChangePerspective)
        model.sendStory(.changePerspective, token: valid.token)
        _ = try await model.finishedSnapshot()
        #expect(model.personal?.report.filmCount == 0 && model.perspective == .personal)
        model.startStory(generation: model.generation)
        #expect(model.storyPage == nil && !model.canOpenCard)
    }

    @Test func textOnlyContributionsProduceAnOpeningAndCardWithoutAnInventedGrade() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        setup.movies.movies = setup.movies.movies.filter { $0.id == Club.id(14) }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let report = try await model.openPersonalYear()
        #expect(report.report.filmCount == 1 && report.report.numericCount == 0)
        model.startStory(generation: model.generation)
        let page = try #require(model.storyPage)
        #expect(page.filmCount == 1 && page.highlightCount == 0)
        #expect(page.scenes == [.opening, .calendar, .finale])
        model.sendStory(.jump(.calendar), token: page.token)
        let current = try #require(model.storyPage)
        #expect(current.scene == .calendar && current.highlightCount == 0)
        #expect(current.reel.month == 3 && current.reel.films.map(\.day) == [20])
        #expect(current.reel.films.map(\.title) == ["Nebel"])
        model.sendStory(.next, token: current.token)
        let finale = try #require(model.storyPage)
        #expect(finale.scene == .finale)
        model.sendStory(.openCard, token: finale.token)
        #expect(model.cardEditor?.perspective == .personal)
        #expect(model.cardEditor?.isAvailable(.average) == false)
    }
}
#endif
