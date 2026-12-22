#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewCreditJourneyTests {
    private typealias Action = YearInReviewStoryAction

    @Test func switchingPeopleAndRolesOnlySwapsTheAdmittedFilms() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.prepareCredits()
        let call = YearInReviewProfileProbe()
        let model = setup.owner(work: call.work())
        defer { model.close() }
        model.start()
        let club = try await model.finishedSnapshot()
        #expect(model.currentCreditPage == nil && call.personal.value == 0)
        let first = try await model.beginCredits()
        let original = try #require(model.personal)
        #expect(first.scenes == [.opening, .calendar, .memory, .twin, .credits, .personalAward, .finale])
        #expect(first.reel.credits?.person.name == "Liv Berg")
        #expect(first.reel.films.map(\.title) == ["Brücke", "Flut", "Nebel"])
        let key = first.reel.token
        for rejected in [Action.selectCreditRole(.cast, token: key), .selectCreditPerson(66_003, token: key),
                         .selectCreditPerson(0, token: key), .selectCreditPage(1, token: key),
                         .selectMonth(1, token: key), .answerMemory(6, token: key)] {
            model.sendStory(rejected, token: first.token)
            #expect(model.storyPage == first)
        }
        model.sendStory(.selectCreditPerson(66_002, token: key), token: first.token)
        let second = try #require(model.storyPage)
        #expect(second.reel.credits?.person.name == "Jonas Bell")
        #expect(second.reel.films.map(\.title) == ["Brücke", "Hafen", "Flut"])
        #expect(second.reel.token != key && first.token == second.token)
        model.sendStory(.selectCreditRole(.directors, token: key), token: second.token)
        #expect(model.storyPage == second)
        model.sendStory(.selectCreditRole(.directors, token: second.reel.token), token: second.token)
        let ada = try #require(model.storyPage)
        #expect(ada.reel.credits?.person.name == "Ada Winter" && ada.reel.credits?.total == 1)
        #expect(ada.reel.films.map(\.title) == ["Hafen", "Nebel"])
        model.sendStory(.next, token: ada.token)
        let award = try #require(model.storyPage)
        #expect(award.scene == .personalAward && award.reel.credits == nil && model.currentCreditPage == nil)
        model.sendStory(.previous, token: award.token)
        let back = try #require(model.storyPage)
        #expect(back.reel.credits == ada.reel.credits && back.reel.token != ada.reel.token)
        model.sendStory(.showChapters, token: back.token)
        let menu = try #require(model.storyPage)
        #expect(menu.reel.credits == nil && menu.reel.films.isEmpty && model.currentCreditPage == nil)
        model.sendStory(.hideChapters, token: menu.token)
        #expect(model.currentCreditPage == ada.reel.credits)
        model.sendStory(.restart, token: model.story.token)
        model.sendStory(.jump(.credits), token: model.story.token)
        #expect(model.currentCreditPage == first.reel.credits)
        #expect(model.personal == original && model.snapshot == club)
        #expect(call.shared.indexes.value == 1 && call.shared.reports.value == 1 && call.personal.value == 1)
    }

    @Test func textOnlyCreditsArePagedByUUIDWithoutExposingTheFourthTiedPerson() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.prepareCredits(YearInReviewModelSetup.longCreditYear())
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let page = try await model.beginCredits()
        #expect(page.scenes == [.opening, .calendar, .credits, .finale])
        let first = try #require(page.reel.credits)
        #expect(first.total == 4 && first.people.map(\.id) == [61, 62, 63] && first.roles == [.cast])
        #expect(first.pages == 3 && first.page == 0 && first.portraitFilms.count == 3)
        model.sendStory(.selectCreditPerson(64, token: page.reel.token), token: page.token)
        model.sendStory(.selectCreditRole(.directors, token: page.reel.token), token: page.token)
        for invalid in [-1, 0, 2, Int.max] {
            model.sendStory(.selectCreditPage(invalid, token: page.reel.token), token: page.token)
        }
        #expect(model.storyPage == page)
        var ids = first.films.map(\.id)
        for index in 1..<3 {
            let before = try #require(model.storyPage)
            model.sendStory(.selectCreditPage(index, token: before.reel.token), token: page.token)
            let current = try #require(model.currentCreditPage)
            #expect(current.page == index && current.films.count <= 3)
            #expect(current.portraitFilms == first.portraitFilms)
            ids += current.films.map(\.id)
        }
        let expected = (40..<47).map { YearInReviewHistory.id(UInt8($0)) }
        #expect(ids == expected)
        let last = try #require(model.storyPage)
        model.sendStory(.selectCreditPerson(62, token: last.reel.token), token: last.token)
        let other = try #require(model.currentCreditPage)
        #expect(other.person.name == first.person.name && other.person.id != first.person.id)
        #expect(other.page == 0 && other.films == first.films)
    }
}
#endif
