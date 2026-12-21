#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewStoryRevocationTests {
    private typealias Club = YearInReviewHistory

    @Test func aTabCoveredBeforeItsFirstAppearanceCannotIssueAnAction() async throws {
        let fixture = try YearInReviewEntryFixture()
        defer { fixture.cleanup() }
        try await fixture.stores.prepare()
        fixture.submit(try fixture.request())
        let shell = fixture.shell
        let opening = try #require(shell.yearInReviewOpening)
        shell.selectedTab = .movies
        let mounted = opening.start(movies: fixture.stores.movies, users: fixture.stores.users, clock: fixture.clock)
        let model = try #require(mounted)
        _ = try await model.finishedSnapshot()
        let stamp = model.generation
        let control = model.story.token
        model.startStory(generation: stamp)
        #expect(!model.canStartStory && !model.canOpenCard && model.imageAccess == nil)
        #expect(model.storyPage == nil && !model.acceptsReport(generation: stamp, control: control))
        model.setStoryBackgrounded(true)
        shell.selectedTab = .stats
        #expect(!model.canStartStory && model.storyPage == nil)
        model.setStoryBackgrounded(false)
        #expect(model.canStartStory && model.canOpenCard && model.imageAccess != nil)
        #expect(!model.acceptsReport(generation: stamp, control: control))
        model.startStory(generation: model.generation)
        #expect(model.storyPage?.scene == .opening && shell.statsPath.count == 1)
    }

    @Test func aShortReadGapAndAnIdenticalRepublicationEachRetireThePosition() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let movies = setup.movies
        let key = movies.groupKey(movies.currentGroupId)
        let report = model.generation
        let control = model.story.token
        #expect(model.acceptsReport(generation: report, control: control))
        movies.cacheLoadErrors[key] = "Unlesbar"
        #expect(model.visiblePhase == .unavailable)
        let retry = model.story.token
        #expect(model.profile == nil && !model.canStartStory && !model.canOpenCard)
        #expect(model.acceptsReport(generation: report, control: retry))
        movies.cacheLoadErrors.removeValue(forKey: key)
        #expect(model.generation == report)
        #expect(!model.acceptsReport(generation: report, control: control))
        #expect(model.acceptsReport(generation: report, control: model.story.token))
        model.startStory(generation: model.generation)
        let first = try #require(model.storyPage)
        model.sendStory(.jump(.finale), token: first.token)
        let finale = try #require(model.storyPage)
        // No intervening view read is needed to detect a transient denial.
        movies.ratingRestoreErrors[key] = "Unlesbar"
        movies.ratingRestoreErrors.removeValue(forKey: key)
        model.sendStory(.openCard, token: finale.token)
        #expect(model.storyPage == nil && model.cardID == nil)
        model.startStory(generation: model.generation)
        let fresh = try #require(model.storyPage)
        #expect(fresh.scene == .opening && first.token != fresh.token)
        let sameFilms = movies.movies
        movies.movies = []
        #expect(model.storyPage == nil)
        movies.movies = sameFilms
        _ = try await model.finishedSnapshot()
        model.sendStory(.next, token: fresh.token)
        #expect(model.storyPage == nil)
        model.startStory(generation: model.generation)
        let active = try #require(model.storyPage)
        movies.isRepairingMovieCache = true
        #expect(model.storyPage == nil && model.snapshot == nil)
        movies.isRepairingMovieCache = false
        _ = try await model.finishedSnapshot()
        model.sendStory(.next, token: active.token)
        #expect(model.storyPage == nil)
    }

    @Test func backgroundCancelsImageWorkAndOnlyTheSameDayCanResumeThePosition() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let probe = try await YearInReviewImageProbe(held: 1, failHeld: true)
        defer { probe.gate.release() }
        let opening = try await setup.openImages(probe.client)
        defer { opening.close() }
        let model = try #require(opening.model)
        model.startStory(generation: model.generation)
        let first = try #require(model.storyPage)
        model.sendStory(.next, token: first.token)
        let current = try #require(model.storyPage)
        #expect(probe.requests.isEmpty)
        let poster = try YearInReviewImageRequest.poster(11)
        let ticket = try model.startImages([poster])
        try await probe.waitUntilHeld()
        let oldAccess = try #require(model.imageAccess)
        let held = try #require(model.imageWorkersForTesting.first)
        model.setStoryBackgrounded(true)
        #expect(held.isCancelled && model.storyPage == nil)
        #expect(model.imageState(for: poster, ticket: ticket).isHidden)
        model.sendStory(.close, token: current.token)
        model.setStoryBackgrounded(false)
        let restored = try #require(model.storyPage)
        #expect(restored.scene == .highlight && restored.token != current.token)
        let plan = YearInReviewImagePlan(current: .init([poster]))
        let denied = model.prepareImages(plan, access: oldAccess)
        #expect(denied == nil)
        probe.gate.release()
        await held.value
        #expect(model.storyPage == restored && probe.requests.count == 1)
        #expect(model.imageState(for: poster, ticket: ticket).isHidden)
        model.setStoryBackgrounded(true)
        setup.now = Club.instant("2026-10-01T00:00:00Z")
        model.setStoryBackgrounded(false)
        let october = try await model.finishedSnapshot()
        #expect(october.currentMonth == 10 && model.storyPage == nil)
        model.sendStory(.next, token: restored.token)
        #expect(model.storyPage == nil)
        model.startStory(generation: model.generation)
        let fresh = try #require(model.storyPage)
        #expect(fresh.cutoff == YearInReviewViewText.cutoff(october))
        #expect(fresh.scene == .opening && fresh.token != first.token)
    }
}
#endif
