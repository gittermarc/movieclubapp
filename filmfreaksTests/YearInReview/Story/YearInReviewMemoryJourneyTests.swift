#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewMemoryJourneyTests {
    private typealias Club = YearInReviewHistory
    private typealias Action = YearInReviewStoryAction

    @Test func aWholePersonalRunIsReadOnlyAndTheCardRequiresItsOwnChoices() async throws {
        let setup = try YearInReviewModelSetup()
        let fixture = setup.rig.fixture
        defer { fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let probe = YearInReviewProfileProbe()
        let model = setup.owner(work: probe.work())
        defer { model.close() }
        model.start()
        let club = try await model.finishedSnapshot()
        #expect(model.selectedPersonalScenes == nil && probe.personal.value == 0)
        let mine = try await model.openPersonalYear()
        let films = setup.movies.movies
        let revision = setup.movies.libraryRevision
        let writes = fixture.journal.writes.count
        let sent = fixture.cloud.sent.count
        let domain = NSDictionary(dictionary: fixture.defaults.persistentDomain(forName: fixture.defaultsName) ?? [:])
        let paths = try files(in: fixture.rootURL)
        model.startStory(generation: model.generation)
        let first = try #require(model.storyPage)
        #expect(first.scenes == [.opening, .calendar, .memory, .twin, .personalAward, .finale])
        #expect(first.filmCount == 4 && first.highlightCount == 3 && first.personal == nil)
        model.sendStory(.jump(.memory), token: first.token)
        let question = try #require(model.storyPage)
        let choices = try #require(question.memory?.choices)
        try #require(choices.count == 3 && choices[1] == 6)
        #expect(question.club == nil && question.personal == nil && question.memory?.correct == nil)
        #expect(question.reel.films.map(\.title) == ["Hafen"])
        let answer = Action.answerMemory(choices[0], token: question.reel.token)
        model.sendStory(.answerMemory(0, token: question.reel.token), token: question.token)
        model.sendStory(.answerQuiz(nil, token: question.reel.token), token: question.token)
        model.sendStory(.retryMemory(token: question.reel.token), token: question.token)
        #expect(model.storyPage == question)
        model.sendStory(answer, token: question.token)
        let result = try #require(model.storyPage)
        #expect(result.memory?.correct == false && result.memory?.choices.isEmpty == true)
        #expect(result.personal?.gaps.first?.gap.difference == -3)
        #expect(result.token != question.token && result.reel.token != question.reel.token)
        model.sendStory(answer, token: question.token)
        model.sendStory(.answerMemory(6, token: result.reel.token), token: result.token)
        model.sendStory(.openCard, token: result.token)
        #expect(model.storyPage == result && model.cardEditor == nil)
        model.sendStory(.next, token: result.token)
        let twin = try #require(model.storyPage)
        #expect(twin.scene == .twin && twin.personal?.twins.first?.name == "B")
        #expect(twin.memory == nil && twin.reel.films.isEmpty && !twin.reel.permitsExplicitLoad)
        model.sendStory(.next, token: twin.token)
        let award = try #require(model.storyPage)
        #expect(award.scene == .personalAward && award.reel.films.map(\.title) == ["Flut"])
        #expect(award.personal?.awards.first?.score.value == 9)
        model.sendStory(.next, token: award.token)
        let last = try #require(model.storyPage)
        #expect(last.scene == .finale && last.personal == nil && last.memory == nil)
        model.sendStory(.openCard, token: last.token)
        let editor = try #require(model.cardEditor)
        #expect(editor.perspective == .personal && editor.filmCount == 4)
        #expect(!editor.isSelected(.average) && !editor.isSelected(.title))
        #expect(editor.content.highlights == [.month(number: 3, filmCount: 3), .genre(name: "Thriller", filmCount: 3)])
        let card = try #require(model.cardID)
        model.closeCard(cardID: card)
        let returned = try #require(model.storyPage)
        model.sendStory(.jump(.memory), token: returned.token)
        #expect(model.storyPage?.memory == result.memory)
        #expect(model.personal == mine && model.snapshot == club)
        #expect(probe.shared.indexes.value == 1 && probe.shared.reports.value == 1 && probe.personal.value == 1)
        #expect(setup.movies.movies == films && setup.movies.libraryRevision == revision)
        #expect(fixture.journal.writes.count == writes && fixture.cloud.sent.count == sent)
        let settings = NSDictionary(dictionary: fixture.defaults.persistentDomain(forName: fixture.defaultsName) ?? [:])
        let unchanged = try files(in: fixture.rootURL) == paths
        #expect(unchanged && settings == domain)
    }

    private func files(in root: URL) throws -> [String: Data] {
        let manager = FileManager.default
        guard manager.fileExists(atPath: root.path) else { return [:] }
        var result: [String: Data] = [:]
        for path in try manager.subpathsOfDirectory(atPath: root.path) {
            let file = root.appendingPathComponent(path)
            let info = try file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
            try #require(info.isSymbolicLink != true)
            if info.isRegularFile == true { result[path] = try Data(contentsOf: file) }
        }
        return result
    }

    @Test func replayRotatesOnceAndNavigationNeverResolvesTheQuestion() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        try await model.openPersonalYear()
        model.startStory(generation: model.generation)
        model.sendStory(.jump(.memory), token: model.story.token)
        var positions: Set<Int> = []
        for attempt in 0..<3 {
            let initial = try #require(model.storyPage)
            let slot = try #require(initial.memory?.choices.firstIndex(of: 6))
            positions.insert(slot)
            model.sendStory(.showChapters, token: initial.token)
            let menu = try #require(model.storyPage)
            #expect(menu.memory == nil && menu.personal == nil && menu.reel.films.isEmpty)
            model.sendStory(.hideChapters, token: menu.token)
            model.sendStory(.next, token: model.story.token)
            model.sendStory(.previous, token: model.story.token)
            let restored = try #require(model.storyPage)
            #expect(restored.memory == initial.memory && restored.token != initial.token)
            let guess: Int? = attempt == 0 ? nil : 6
            model.sendStory(.answerMemory(guess, token: restored.reel.token), token: restored.token)
            let resolved = try #require(model.storyPage)
            #expect(resolved.memory?.revealed == true && resolved.memory?.canRetry == true)
            #expect(resolved.memory?.correct == guess.map { $0 == 6 })
            let retry = Action.retryMemory(token: resolved.reel.token)
            model.sendStory(retry, token: resolved.token)
            let restarted = try #require(model.storyPage)
            model.sendStory(retry, token: restarted.token)
            #expect(model.storyPage == restarted && restarted.memory?.revealed == false)
        }
        #expect(positions == [0, 1, 2])
    }
}
#endif
