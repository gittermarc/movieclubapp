#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewAcceptanceRun {
    let model: YearInReviewModel
    let state: YearInReviewJourneyState

    @discardableResult
    private func send(_ action: YearInReviewStoryAction,
                      expecting scene: YearInReviewStoryScene) throws -> YearInReviewStoryPage {
        let old = try #require(model.storyPage)
        model.sendStory(action, token: old.token)
        let page = try #require(model.storyPage)
        try #require(page.scene == scene && page.perspective == old.perspective)
        try state.verify(scene.rawValue)
        return page
    }

    func play(_ perspective: YearInReviewPerspective) throws {
        model.startStory(generation: model.generation)
        let first = try #require(model.storyPage)
        try #require(first.perspective == perspective && first.scene == .opening && first.year == 2026)
        #expect(first.reel.films.count == (perspective == .club ? 5 : 4))
        let march = try send(.next, expecting: .calendar)
        #expect(march.reel.month == 3 && march.reel.films.map(\.title) == ["Hafen", "Flut", "Nebel"])
        let january = try send(.selectMonth(1, token: march.reel.token), expecting: .calendar)
        #expect(january.reel.films.map(\.title) == ["Brücke"])
        if perspective == .club {
            try playClub()
        } else {
            try playPersonal()
        }
        let finale = try send(.next, expecting: .finale)
        model.sendStory(.openCard, token: finale.token)
        let card = try #require(model.cardID)
        model.sendStory(.openCard, token: finale.token)
        #expect(model.cardID == card && model.storyPage == nil)
        #expect(model.cardGeometry == .card && model.coverControl(cardID: card) == nil)
        try state.verify("Kartenentwurf")
    }

    private func playClub() throws {
        let first = try send(.next, expecting: .quiz)
        try #require(first.quiz?.revealed == false && first.club == nil)
        let wrong = YearInReviewStoryAction.answerQuiz(YearInReviewHistory.id(11), token: first.reel.token)
        let result = try send(wrong, expecting: .quiz)
        #expect(result.quiz?.correct == false && result.reel.films.map(\.title) == ["Hafen"])
        try send(.jump(.finale), expecting: .finale)
        try send(.restart, expecting: .opening)
        try send(.next, expecting: .calendar)
        let second = try send(.next, expecting: .quiz)
        model.sendStory(wrong, token: first.token)
        #expect(model.storyPage == second && second.quiz?.revealed == false)
        let correct = YearInReviewStoryAction.answerQuiz(YearInReviewHistory.id(12), token: second.reel.token)
        let revealed = try send(correct, expecting: .quiz)
        #expect(revealed.quiz?.correct == true && revealed.club?.disputes.first?.votes == [6, 8, 10])
        let genres = try send(.next, expecting: .genres)
        #expect(genres.reel.films.map(\.title) == ["Brücke", "Hafen", "Nebel"])
        let award = try send(.next, expecting: .award)
        #expect(award.reel.films.map(\.title) == ["Flut"] && award.club?.awards.first?.threeNines == true)
    }

    private func playPersonal() throws {
        let question = try send(.next, expecting: .memory)
        try #require(question.personal == nil && question.reel.films.map(\.title) == ["Hafen"])
        let result = try send(.answerMemory(6, token: question.reel.token), expecting: .memory)
        let gap = try #require(result.personal?.gaps.first?.gap)
        #expect(result.memory?.correct == true && gap.value == 6 && gap.otherAverage == 9 && gap.otherCount == 2)
        let twin = try send(.next, expecting: .twin)
        #expect(twin.personal?.twins.first?.name == "B")
        let liv = try send(.next, expecting: .credits)
        #expect(liv.reel.credits?.person.name == "Liv Berg")
        #expect(liv.reel.films.map(\.title) == ["Brücke", "Flut", "Nebel"])
        let jonas = try send(.selectCreditPerson(66_002, token: liv.reel.token), expecting: .credits)
        #expect(jonas.reel.credits?.person.name == "Jonas Bell")
        #expect(jonas.reel.films.map(\.title) == ["Brücke", "Hafen", "Flut"])
        let ada = try send(.selectCreditRole(.directors, token: jonas.reel.token), expecting: .credits)
        #expect(ada.reel.credits?.person.name == "Ada Winter")
        #expect(ada.reel.films.map(\.title) == ["Hafen", "Nebel"])
        let award = try send(.next, expecting: .personalAward)
        #expect(award.reel.films.map(\.title) == ["Flut"] && award.personal?.awards.first?.score.value == 9)
    }
}
#endif
