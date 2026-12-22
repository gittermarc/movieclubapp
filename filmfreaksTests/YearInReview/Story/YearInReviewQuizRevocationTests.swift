#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewQuizRevocationTests {
    private typealias Club = YearInReviewHistory
    private typealias Action = YearInReviewStoryAction

    private func question(in model: YearInReviewModel) throws -> YearInReviewStoryPage {
        if model.storyPage == nil { model.startStory(generation: model.generation) }
        let start = try #require(model.storyPage)
        model.sendStory(.jump(.quiz), token: start.token)
        let page = try #require(model.storyPage)
        try #require(page.scene == .quiz && page.quiz?.revealed == false)
        return page
    }

    @Test func aGuessIsBoundToOneVisibleQuestionAndTheOriginalProfile() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let first = try question(in: model)
        let stale = Action.answerQuiz(Club.id(12), token: first.reel.token)
        model.sendStory(.answerQuiz(Club.id(14), token: first.reel.token), token: first.token)
        model.sendStory(.answerQuiz(nil, token: UUID()), token: first.token)
        #expect(model.storyPage == first)
        model.setStoryCovered(true)
        model.sendStory(stale, token: first.token)
        #expect(model.storyPage == nil && model.selectedClubScenes == nil)
        model.setStoryCovered(false)
        let active = try #require(model.storyPage)
        model.sendStory(stale, token: active.token)
        #expect(active.quiz == first.quiz && active.token != first.token && model.storyPage == active)
        model.sendStory(.changePerspective, token: active.token)
        _ = try await model.finishedSnapshot()
        let personal = try #require(model.storyPage)
        #expect(personal.scenes == [.opening, .calendar, .memory, .twin, .personalAward, .finale])
        #expect(model.selectedClubScenes == nil && personal.quiz == nil && personal.club == nil)
        model.sendStory(.jump(.quiz), token: personal.token)
        #expect(model.storyPage == personal)
        model.sendStory(.changePerspective, token: personal.token)
        let fresh = try question(in: model)
        model.sendStory(stale, token: fresh.token)
        #expect(model.storyPage == fresh)
        setup.users.selectedUser = Club.b
        setup.users.selectedUser = Club.a
        _ = try await model.finishedSnapshot()
        let returned = try question(in: model)
        model.sendStory(.answerQuiz(nil, token: fresh.reel.token), token: returned.token)
        #expect(model.storyPage == returned)
    }

    @Test func identicalLocalPostersBecomeTitleCardsOnlyOnTheQuestion() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let probe = try await YearInReviewImageProbe()
        let opening = try await setup.openImages(probe.client)
        defer { opening.close() }
        let model = try #require(opening.model)
        let page = try question(in: model)
        let spec = try YearInReviewImageRequest.poster(11).spec
        let binding = model.posterBinding
        let first = try #require(binding.bind(reel: page.reel, spec: spec))
        try await model.waitForImages()
        let gallery = binding.display(for: page.reel, mount: first, spec: spec, animate: false)
        #expect(gallery.bitmaps.isEmpty && probe.requests.count == 3)
        model.sendStory(.answerQuiz(Club.id(12), token: page.reel.token), token: page.token)
        let solved = try #require(model.storyPage)
        let next = try #require(binding.bind(reel: solved.reel, spec: spec))
        binding.unbind(first)
        try await model.waitForImages()
        let single = binding.display(for: solved.reel, mount: next, spec: spec, animate: false)
        #expect(single.bitmaps.count == 1 && single.bitmaps[Club.id(12)] != nil)
        #expect(probe.requests.count == 4 && probe.peak <= 2)
    }

    @Test(arguments: [false, true])
    func aLateResolutionCannotRestorePixelOrFailureAfterTheDataReturns(fail: Bool) async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let probe = try await YearInReviewImageProbe(held: 1, failHeld: fail)
        defer { probe.gate.release() }
        let opening = try await setup.openImages(probe.client)
        defer { opening.close() }
        let model = try #require(opening.model)
        let binding = model.posterBinding
        let first = try question(in: model)
        model.sendStory(.answerQuiz(nil, token: first.reel.token), token: first.token)
        let result = try #require(model.storyPage)
        let spec = try YearInReviewImageRequest.poster(12).spec
        let mount = try #require(binding.bind(reel: result.reel, spec: spec))
        try await probe.waitUntilHeld()
        let held = try #require(model.imageWorkersForTesting.first)
        let original = setup.movies.movies
        setup.movies.movies = original.filter { $0.id != Club.id(12) }
        #expect(model.storyPage == nil && held.isCancelled)
        setup.movies.movies = original
        _ = try await model.finishedSnapshot()
        let replacement = try question(in: model)
        model.sendStory(.answerQuiz(nil, token: first.reel.token), token: replacement.token)
        probe.gate.release()
        await held.value
        let retired = binding.display(for: result.reel, mount: mount, spec: spec, animate: false)
        #expect(retired.bitmaps.isEmpty && !retired.failed && retired.load == nil)
        #expect(model.storyPage == replacement && replacement.quiz?.revealed == false)
        #expect(replacement.reel.token != first.reel.token)
    }
}
#endif
