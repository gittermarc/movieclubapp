#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewCreditBindingTests {
    private typealias Club = YearInReviewHistory
    private typealias Request = YearInReviewImageRequest

    @Test func onlyTheLiveMountCanRequestItsVisibleFacesAndKeepTheCropsWithinARole() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.prepareCredits()
        let probe = try await YearInReviewPortraitProbe()
        let opening = try await setup.openImages(probe.client())
        defer { opening.close() }
        let model = try #require(opening.model)
        let first = try await model.beginCredits()
        let mine = try #require(model.personal)
        let binding = model.posterBinding
        let spec = try Request.poster(11, scale: 2).spec
        let mount = try #require(binding.bind(reel: first.reel, spec: spec))
        try await model.waitForImages()
        #expect(mount.portraits.count == 2)
        #expect(mount.portraits.compactMap(\.role) == [.cast, .cast])
        #expect(mount.portraits.first?.filmIDs == [Club.id(14), Club.id(13), Club.id(11)])
        #expect(mount.portraits.first?.spec.target.width == 2 * spec.target.width)
        #expect(probe.people.isEmpty && probe.images.isEmpty)
        let original = binding.display(for: first.reel, mount: mount, spec: spec, animate: false)
        #expect(original.personIDs == [66_001, 66_002] && original.portraits.isEmpty)
        let stale = try #require(original.load)
        let again = try #require(binding.bind(reel: first.reel, spec: spec))
        binding.unbind(mount)
        stale()
        #expect(probe.people.isEmpty && model.imageWorkersForTesting.isEmpty)
        let display = binding.display(for: first.reel, mount: again, spec: spec, animate: false)
        let load = try #require(display.load)
        load()
        load()
        try await model.waitForImages()
        let loaded = binding.display(for: first.reel, mount: again, spec: spec, animate: false)
        #expect(loaded.load == nil && loaded.personIDs.isEmpty && loaded.portraits.count == 2)
        #expect(probe.people.sorted() == [66_001, 66_002] && probe.images.count == 2 && probe.peak <= 2)
        model.sendStory(.selectCreditPerson(66_002, token: first.reel.token), token: first.token)
        let jonas = try #require(model.storyPage)
        let next = try #require(binding.bind(reel: jonas.reel, spec: spec))
        try await model.waitForImages()
        let newPage = binding.display(for: jonas.reel, mount: next, spec: spec, animate: false)
        #expect(newPage.portraits.count == 2 && newPage.load == nil && probe.people.count == 2)
        model.sendStory(.selectCreditRole(.directors, token: jonas.reel.token), token: jonas.token)
        let ada = try #require(model.storyPage)
        let last = try #require(binding.bind(reel: ada.reel, spec: spec))
        try await model.waitForImages()
        let director = binding.display(for: ada.reel, mount: last, spec: spec, animate: false)
        #expect(director.personIDs == [66_003] && director.portraits.isEmpty)
        #expect(last.portraits.first?.role == .directors)
        #expect(last.portraits.first?.filmIDs == [Club.id(14), Club.id(12)])
        let expired = try #require(director.load)
        model.sendStory(.next, token: ada.token)
        expired()
        #expect(probe.people.count == 2 && model.imageWorkersForTesting.isEmpty)
        #expect(model.personal == mine && model.storyPage?.scene == .personalAward)
    }

    @Test(arguments: ["profile", "year", "group", "read", "role", "day"])
    func lateDetailsNeverAuthorizeTheNextPhoto(change: String) async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.prepareCredits()
        let probe = try await YearInReviewPortraitProbe(held: 2)
        defer { probe.gate.release() }
        let opening = try await setup.openImages(probe.client())
        defer { opening.close() }
        let model = try #require(opening.model)
        let page = try await model.beginCredits()
        let binding = model.posterBinding
        let spec = try Request.poster(11).spec
        let mount = try #require(binding.bind(reel: page.reel, spec: spec))
        try await model.waitForImages()
        let display = binding.display(for: page.reel, mount: mount, spec: spec, animate: false)
        let load = try #require(display.load)
        load()
        try await probe.waitUntilHeld()
        let held = model.imageWorkersForTesting
        try #require(held.count == 2)
        switch change {
        case "profile":
            setup.users.selectedUser = Club.b
            setup.users.selectedUser = Club.a
            _ = try await model.beginCredits()
        case "year":
            model.select(year: 2025, generation: model.generation)
            _ = try await model.finishedSnapshot()
        case "group":
            setup.users.currentGroupId = "review-b"
            setup.users.currentGroupId = setup.movies.currentGroupId
        case "read":
            let key = setup.movies.groupKey(setup.movies.currentGroupId)
            setup.movies.cacheLoadErrors[key] = "Unlesbar"
            setup.movies.cacheLoadErrors.removeValue(forKey: key)
        case "role":
            model.sendStory(.selectCreditRole(.directors, token: page.reel.token), token: page.token)
        default:
            setup.now = Club.instant("2026-10-01T04:00:00Z")
            #expect(model.storyPage == nil)
        }
        #expect(held.allSatisfy { $0.isCancelled })
        probe.gate.release()
        try await model.waitForImages()
        load()
        let hidden = binding.display(for: page.reel, mount: mount, spec: spec, animate: false)
        #expect(hidden.portraits.isEmpty && hidden.bitmaps.isEmpty && !hidden.failed && hidden.load == nil)
        #expect(probe.images.isEmpty && probe.people.sorted() == [66_001, 66_002])
    }
}
#endif
