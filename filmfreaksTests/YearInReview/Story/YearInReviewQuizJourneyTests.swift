#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewQuizJourneyTests {
    private typealias Club = YearInReviewHistory
    private typealias Page = YearInReviewStoryPage
    private typealias Action = YearInReviewStoryAction

    @Test func aWholeRunUsesTheSameReportAndLeavesAllCardDefaultsIntact() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let probe = YearInReviewProfileProbe()
        let model = setup.owner(work: probe.work())
        defer { model.close() }
        model.start()
        let original = try await model.finishedSnapshot()
        model.startStory(generation: model.generation)
        let first = try #require(model.storyPage)
        #expect(first.scenes == [.opening, .calendar, .quiz, .genres, .award, .finale])
        #expect(first.club == nil && first.quiz == nil)
        model.sendStory(.next, token: first.token)
        let calendar = try #require(model.storyPage)
        model.sendStory(.selectMonth(1, token: calendar.reel.token), token: calendar.token)
        let january = try #require(model.storyPage)
        model.sendStory(.next, token: january.token)
        let question = try #require(model.storyPage)
        try verifyQuestion(question)
        let guess = Action.answerQuiz(Club.id(11), token: question.reel.token)
        model.sendStory(guess, token: question.token)
        let result = try #require(model.storyPage)
        #expect(result.token != question.token && result.reel.token != question.reel.token)
        #expect(result.quiz?.revealed == true && result.quiz?.correct == false)
        #expect(result.reel.films.map(\.title) == ["Hafen"])
        #expect(result.club?.disputes.first?.votes == [6, 8, 10])
        #expect(!result.reel.distinguishPosters && result.reel.month == nil)
        model.sendStory(guess, token: question.token)
        model.sendStory(.answerQuiz(nil, token: result.reel.token), token: result.token)
        #expect(model.storyPage == result)
        model.sendStory(.next, token: result.token)
        let genres = try #require(model.storyPage)
        #expect(genres.scene == .genres && genres.quiz == nil)
        #expect(genres.reel.films.map(\.title) == ["Brücke", "Hafen", "Nebel"])
        #expect(genres.club?.coveredFilmCount == 4 && genres.club?.genreCount == 1)
        model.sendStory(.next, token: genres.token)
        let trophy = try #require(model.storyPage)
        #expect(trophy.scene == .award && trophy.reel.films.map(\.title) == ["Flut"])
        #expect(trophy.club?.awards.first?.threeNines == true)
        model.sendStory(.openCard, token: trophy.token)
        #expect(model.cardEditor == nil && model.storyPage == trophy)
        model.sendStory(.next, token: trophy.token)
        let last = try #require(model.storyPage)
        #expect(last.scene == .finale && last.club == nil && last.reel.films.isEmpty)
        model.sendStory(.openCard, token: last.token)
        let id = try #require(model.cardID)
        let editor = try #require(model.cardEditor)
        #expect(editor.isSelected(.month) && editor.isSelected(.genre))
        #expect(!editor.isSelected(.title) && !editor.isSelected(.average))
        #expect(model.storyPage == nil && model.selectedClubScenes == nil)
        model.closeCard(cardID: id)
        let returned = try #require(model.storyPage)
        model.sendStory(.jump(.quiz), token: returned.token)
        let again = try #require(model.storyPage)
        #expect(again.quiz == result.quiz && again.token != result.token)
        model.sendStory(.previous, token: again.token)
        #expect(model.storyPage?.scene == .calendar)
        #expect(model.snapshot == original)
        #expect(probe.shared.indexes.value == 1 && probe.shared.reports.value == 1 && probe.personal.value == 0)
    }

    @Test func chapterChangesKeepChoicesAndReplayCyclesAllSolutionPositions() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        model.startStory(generation: model.generation)
        var positions: Set<Int> = []
        for attempt in 0..<3 {
            let opening = try #require(model.storyPage)
            model.sendStory(.jump(.quiz), token: opening.token)
            let first = try #require(model.storyPage)
            try verifyQuestion(first)
            let slot = try #require(first.reel.films.firstIndex { $0.id == Club.id(12) })
            positions.insert(slot)
            model.sendStory(.next, token: first.token)
            let skipped = try #require(model.storyPage)
            #expect(skipped.scene == .genres && skipped.quiz == nil)
            model.sendStory(.previous, token: skipped.token)
            let returned = try #require(model.storyPage)
            #expect(returned.quiz == first.quiz && returned.token != first.token)
            model.sendStory(.showChapters, token: returned.token)
            let menu = try #require(model.storyPage)
            #expect(menu.quiz == nil && menu.club == nil && menu.reel.films.isEmpty)
            model.sendStory(.answerQuiz(nil, token: menu.reel.token), token: menu.token)
            #expect(model.storyPage == menu)
            model.sendStory(.hideChapters, token: menu.token)
            let current = try #require(model.storyPage)
            #expect(current.quiz == first.quiz)
            let guess: UUID? = attempt == 0 ? nil : Club.id(12)
            model.sendStory(.answerQuiz(guess, token: current.reel.token), token: current.token)
            let result = try #require(model.storyPage)
            #expect(result.quiz?.revealed == true)
            if attempt == 0 {
                #expect(result.quiz?.correct == nil)
            } else {
                #expect(result.quiz?.correct == true)
            }
            #expect(result.reel.films.map(\.title) == ["Hafen"])
            model.sendStory(.restart, token: result.token)
        }
        #expect(positions == Set([0, 1, 2]))
    }

    private func verifyQuestion(_ page: Page) throws {
        let quiz = try #require(page.quiz)
        #expect(!quiz.revealed && quiz.correct == nil && page.club == nil)
        #expect(page.scene == .quiz && page.reel.distinguishPosters)
        #expect(page.reel.films == quiz.choices && quiz.choices.count == 3)
        #expect(Set(quiz.choices.map(\.title)) == Set(["Brücke", "Hafen", "Flut"]))
    }
}
#endif
