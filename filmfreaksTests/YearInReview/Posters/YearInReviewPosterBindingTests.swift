#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewPosterBindingTests {
    private typealias Club = YearInReviewHistory
    private typealias Request = YearInReviewImageRequest

    @Test func theEmptyMeasurementClientNeverCapturesACatalogOrStartsAWorker() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let opening = try await setup.openImages(.empty)
        defer { opening.close() }
        let model = try #require(opening.model)
        let entry = try #require(model.entryReel)
        let spec = try Request.poster(11).spec
        let mount = model.posterBinding.bind(reel: entry, spec: spec)
        #expect(mount == nil && model.imageCatalogForTesting == nil)
        #expect(model.imageWorkersForTesting.isEmpty)
    }

    private func prepare(_ setup: YearInReviewModelSetup) {
        setup.users.selectedUser = Club.a
        setup.movies.movies = setup.movies.movies.enumerated().map { index, film in
            var copy = film
            copy.posterPath = "/film-\(index).jpg"
            return copy
        }
    }

    @Test func entryIsLocalAndTheSameOpeningCanOnlyAnimateOnceAcrossMounts() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        prepare(setup)
        let probe = try await YearInReviewPosterNetworkProbe()
        probe.cached = [Club.id(14)]
        let opening = try await setup.openImages(probe.client)
        defer { opening.close() }
        let model = try #require(opening.model)
        let binding = model.posterBinding
        let spec = try Request.poster(11).spec
        let large = try Request.poster(11, scale: 3).spec
        let entry = try #require(model.entryReel)
        #expect(!binding.shouldAnimate(entry) && probe.reads.isEmpty)
        let preview = try #require(binding.bind(reel: entry, spec: spec))
        try await model.waitForImages()
        let shown = binding.display(for: entry, mount: preview, spec: spec, animate: false)
        #expect(shown.load == nil && shown.bitmaps.count == 1)
        #expect(shown.bitmaps[Club.id(14)] != nil && probe.reads.count == 5)
        model.startStory(generation: model.generation)
        let page = try #require(model.storyPage)
        #expect(binding.shouldAnimate(page.reel))
        #expect(binding.bind(reel: entry, spec: spec) == nil)
        let first = try #require(binding.bind(reel: page.reel, spec: spec))
        let replacement = try #require(binding.bind(reel: page.reel, spec: spec))
        #expect(first.ticket == replacement.ticket && first != replacement)
        binding.unbind(first)
        binding.unbind(preview)
        try await model.waitForImages()
        #expect(!binding.shouldAnimate(page.reel))
        let live = binding.display(for: page.reel, mount: replacement, spec: spec, animate: false)
        let oldLoad = try #require(live.load)
        let resized = binding.display(for: page.reel, mount: replacement, spec: large, animate: false)
        #expect(resized.load == nil && resized.bitmaps.isEmpty)
        let current = try #require(binding.bind(reel: page.reel, spec: large))
        try await model.waitForImages()
        oldLoad()
        #expect(!binding.shouldAnimate(page.reel) && probe.downloads.isEmpty)
        binding.unbind(current)
        let retired = binding.display(for: page.reel, mount: current, spec: large, animate: false)
        #expect(retired.load == nil && retired.bitmaps.isEmpty)
        model.sendStory(.restart, token: page.token)
        let replay = try #require(model.storyPage)
        #expect(binding.shouldAnimate(replay.reel) && replay.reel.films == page.reel.films)
    }

    @Test func staleMonthActionsAndStaleRetriesCannotSendAnything() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        prepare(setup)
        let work = YearInReviewBuildProbe()
        let probe = try await YearInReviewPosterNetworkProbe()
        probe.failing = ["film-3.jpg"]
        let opening = try await setup.openImages(probe.client, work: work.work())
        defer { opening.close() }
        let model = try #require(opening.model)
        let binding = model.posterBinding
        let spec = try Request.poster(12).spec
        let original = try #require(model.snapshot)
        model.startStory(generation: model.generation)
        let intro = try #require(model.storyPage)
        model.sendStory(.next, token: intro.token)
        let march = try #require(model.storyPage)
        let first = try #require(binding.bind(reel: march.reel, spec: spec))
        try await model.waitForImages()
        let expired = binding.display(for: march.reel, mount: first, spec: spec, animate: false)
        let staleTap = try #require(expired.load)
        model.sendStory(.selectMonth(1, token: march.reel.token), token: march.token)
        let january = try #require(model.storyPage)
        model.sendStory(.selectMonth(3, token: january.reel.token), token: january.token)
        let back = try #require(model.storyPage)
        let active = try #require(binding.bind(reel: back.reel, spec: spec))
        try await model.waitForImages()
        staleTap()
        #expect(probe.downloads.isEmpty && probe.reads.count == 6)
        let current = binding.display(for: back.reel, mount: active, spec: spec, animate: false)
        let tap = try #require(current.load)
        tap()
        tap()
        try await model.waitForImages()
        #expect(probe.downloads.map(\.lastPathComponent).sorted() == ["film-1.jpg", "film-2.jpg", "film-3.jpg"])
        let partial = binding.display(for: back.reel, mount: active, spec: spec, animate: false)
        #expect(partial.failed && !partial.loading && partial.bitmaps.count == 2)
        tap()
        #expect(model.imageWorkersForTesting.isEmpty)
        let retry = try #require(partial.load)
        model.setStoryCovered(true)
        retry()
        model.setStoryCovered(false)
        retry()
        #expect(model.imageWorkersForTesting.isEmpty && probe.downloads.count == 3)
        let restored = try #require(model.storyPage)
        #expect(restored.reel.token != back.reel.token)
        #expect(model.snapshot == original && work.indexes.value == 1 && work.reports.value == 1)
    }
}
#endif
