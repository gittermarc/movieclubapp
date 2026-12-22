#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewMemoryRevocationTests {
    private typealias Club = YearInReviewHistory
    private typealias Action = YearInReviewStoryAction

    private func memory(in model: YearInReviewModel) throws -> YearInReviewStoryPage {
        model.startStory(generation: model.generation)
        let first = try #require(model.storyPage)
        model.sendStory(.jump(.memory), token: first.token)
        let page = try #require(model.storyPage)
        try #require(page.perspective == .personal && page.scene == .memory)
        return page
    }

    @Test(arguments: [false, true])
    func aLateImageOrErrorCannotCrossAProfileRoundTrip(fail: Bool) async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let image = try await YearInReviewImageProbe(held: 1, failHeld: fail)
        defer { image.gate.release() }
        let reports = YearInReviewProfileProbe()
        let opening = try await setup.openImages(image.client, work: reports.work())
        defer { opening.close() }
        let model = try #require(opening.model)
        try await model.openPersonalYear()
        let first = try memory(in: model)
        let answer = Action.answerMemory(6, token: first.reel.token)
        model.sendStory(answer, token: first.token)
        let result = try #require(model.storyPage)
        try #require(result.memory?.correct == true)
        let spec = try YearInReviewImageRequest.poster(12).spec
        let binding = model.posterBinding
        let mount = try #require(binding.bind(reel: result.reel, spec: spec))
        try await image.waitUntilHeld()
        let held = try #require(model.imageWorkersForTesting.first)
        setup.users.selectedUser = Club.b
        #expect(model.storyPage == nil && model.selectedPersonalScenes == nil && held.isCancelled)
        setup.users.selectedUser = Club.a
        #expect(model.perspective == .club && model.selectedPersonalScenes == nil)
        try await model.openPersonalYear()
        let replacement = try memory(in: model)
        model.sendStory(answer, token: first.token)
        model.sendStory(answer, token: replacement.token)
        model.sendStory(.retryMemory(token: result.reel.token), token: replacement.token)
        image.gate.release()
        await held.value
        let stale = binding.display(for: result.reel, mount: mount, spec: spec, animate: false)
        #expect(stale.bitmaps.isEmpty && !stale.failed && stale.load == nil)
        #expect(model.storyPage == replacement && replacement.memory?.revealed == false)
        #expect(reports.shared.indexes.value == 1 && reports.shared.reports.value == 1)
        #expect(reports.personal.value == 2)
    }

    @Test func aHiddenRoundRetiresButtonsAndMidnightRetiresTheYearEvidence() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        model.select(year: 2025, generation: model.generation)
        _ = try await model.finishedSnapshot()
        try await model.openPersonalYear()
        let first = try memory(in: model)
        model.setStoryBackgrounded(true)
        let answer = Action.answerMemory(nil, token: first.reel.token)
        model.sendStory(answer, token: first.token)
        #expect(model.storyPage == nil && model.imageAccess == nil && model.selectedPersonalScenes == nil)
        model.setStoryBackgrounded(false)
        let active = try #require(model.storyPage)
        model.sendStory(answer, token: active.token)
        #expect(first.memory == active.memory && active.token != first.token && model.storyPage == active)
        model.sendStory(.answerMemory(nil, token: active.reel.token), token: active.token)
        let answerPage = try #require(model.storyPage)
        #expect(answerPage.memory?.revealed == true && answerPage.personal?.gapCount == 2)
        setup.now = Club.instant("2026-10-01T12:00:00Z")
        #expect(model.storyPage == nil && model.selectedPersonalScenes == nil && model.imageAccess == nil)
        model.refreshTime()
        _ = try await model.finishedSnapshot()
        let fresh = try memory(in: model)
        #expect(fresh.year == 2025 && fresh.memory?.revealed == false)
        model.sendStory(.retryMemory(token: answerPage.reel.token), token: answerPage.token)
        #expect(model.storyPage == fresh)
    }

    @Test func criteriaHaveNeitherAnAnswerNorAReplayAction() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.b
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        try await model.openPersonalYear()
        let direct = try memory(in: model)
        #expect(direct.memory?.revealed == true && direct.memory?.canRetry == false)
        #expect(direct.personal?.gaps.first?.source == .criteria)
        #expect(direct.personal?.gaps.first?.gap.otherCount == 1)
        model.sendStory(.answerMemory(10, token: direct.reel.token), token: direct.token)
        model.sendStory(.retryMemory(token: direct.reel.token), token: direct.token)
        #expect(model.storyPage == direct)
        model.sendStory(.jump(.personalAward), token: direct.token)
        let award = try #require(model.storyPage)
        #expect(award.reel.films.first?.title == "Brücke")
        #expect(award.personal?.awards.first?.score.source == .criteria)
    }
}
#endif
