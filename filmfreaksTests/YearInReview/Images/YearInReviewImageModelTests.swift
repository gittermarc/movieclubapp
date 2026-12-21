#if DEBUG && targetEnvironment(simulator)
import Combine
import Foundation
internal import CoreGraphics
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewImageModelTests {
    private typealias Club = YearInReviewHistory
    private typealias Request = YearInReviewImageRequest

    @Test func emptyOrOutOfPeriodInputNeedsNoCatalogAndCannotDisturbTheReport() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let probe = try await YearInReviewImageProbe()
        let opening = try await setup.openImages(probe.client)
        defer { opening.close() }
        let model = try #require(opening.model)
        let report = try #require(model.snapshot)
        let undated = try Request.poster(16)
        let previous = try Request.poster(21)
        let january = try Request.poster(11)
        let empty = try model.startImages([])
        let denied = try model.startImages([undated, previous, january], month: 3)
        #expect(model.imageState(for: january, ticket: empty).isHidden)
        #expect(model.imageState(for: january, ticket: denied).isHidden)
        #expect(model.snapshot == report)
        #expect(model.imageCatalogForTesting == nil)
        #expect(model.imageWorkersForTesting.isEmpty)
        #expect(probe.requests.isEmpty)
    }

    @Test func aTextOnlyFilmReachesRealPreparedPixelsWithoutAnyStorePublication() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let fixture = YearInReviewImageFixture()
        defer { fixture.dispose() }
        setup.users.selectedUser = Club.a
        let mist = try Request.poster(14)
        let position = try #require(setup.movies.movies.firstIndex { $0.id == mist.filmID })
        setup.movies.movies[position].posterPath = "/mist.jpg"
        let url = try #require(MovieMetadataPresentation.posterURL(path: "/mist.jpg", width: .w185))
        try await fixture.seed(url)
        let revision = setup.movies.libraryRevision
        let publications = TestEventCounter()
        var subscriptions = Set<AnyCancellable>()
        setup.movies.$movies.dropFirst().sink { _ in publications.increment() }.store(in: &subscriptions)
        setup.movies.$backlogMovies.dropFirst().sink { _ in publications.increment() }.store(in: &subscriptions)
        setup.users.$users.dropFirst().sink { _ in publications.increment() }.store(in: &subscriptions)
        setup.users.$selectedUser.dropFirst().sink { _ in publications.increment() }.store(in: &subscriptions)
        defer { subscriptions.removeAll() }

        let opening = try await setup.openImages(fixture.client)
        defer { opening.close() }
        let model = try #require(opening.model)
        let personal = try await model.openPersonalYear()
        #expect(!personal.report.filmIDs.contains(mist.filmID))
        #expect(model.imageCatalogForTesting == nil)
        let light = try Request.poster(15)
        let undated = try Request.poster(16)
        let absent = try Request.poster(12)
        let ticket = try model.startImages([mist, light, undated, absent], month: 3, next: .init([mist], month: 1))
        try await model.waitForImages()
        let prepared = try #require(model.imageState(for: mist, ticket: ticket).bitmap)
        #expect(prepared.image.width == 64 && prepared.image.height == 96)
        #expect(model.imageState(for: mist, in: .next, ticket: ticket).isHidden)
        #expect(model.imageState(for: light, ticket: ticket).isHidden)
        #expect(model.imageState(for: undated, ticket: ticket).isHidden)
        guard case .unavailable = model.imageState(for: absent, ticket: ticket) else {
            Issue.record("Ein zugelassener Film ohne Bild braucht den lokalen Ersatzzustand.")
            return
        }
        #expect(model.personal == personal)
        #expect(setup.movies.libraryRevision == revision)
        #expect(publications.value == 0)
        #expect(await fixture.loads == 0)
    }

    @Test func yearAndPerspectiveReuseOneIndexAndMapWithoutTriggeringOtherImageWork() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let counts = YearInReviewProfileProbe()
        let probe = try await YearInReviewImageProbe()
        let opening = try await setup.openImages(probe.client, work: counts.work())
        defer { opening.close() }
        let model = try #require(opening.model)
        let initialGeneration = model.generation
        let first = try Request.poster(11)
        let mist = try Request.poster(14)
        let previous = try Request.poster(21)
        let ticket = try model.startImages([first, previous])
        try await model.waitForImages()
        let catalog = try #require(model.imageCatalogForTesting)
        #expect(model.generation == initialGeneration)
        #expect(probe.requests == [first])
        model.select(year: 2025, generation: initialGeneration)
        #expect(model.imageState(for: first, ticket: ticket).isHidden)
        _ = try await model.finishedSnapshot()
        _ = try model.startImages([first, previous])
        try await model.waitForImages()
        model.select(year: 2026)
        _ = try await model.finishedSnapshot()
        let clubAccess = try #require(model.imageAccess)
        model.select(perspective: .personal, generation: model.generation)
        #expect(model.imageAccess == nil)
        let plan = YearInReviewImagePlan(current: .init([mist]))
        #expect(model.prepareImages(plan, access: clubAccess) == nil)
        _ = try await model.finishedSnapshot()
        _ = try model.startImages([mist])
        try await model.waitForImages()
        setup.users.selectedUser = Club.b
        try await model.openPersonalYear()
        let empty = try model.startImages([mist])
        #expect(model.imageState(for: mist, ticket: empty).isHidden)
        #expect(model.imageWorkersForTesting.isEmpty)
        #expect(model.personal?.report.memberID == Club.b.id)
        #expect(model.imageCatalogForTesting == catalog)
        #expect(probe.requests == [first, previous, mist])
        #expect(counts.shared.indexes.value == 1)
        #expect(counts.shared.reports.value == 3)
        #expect(counts.personal.value == 2)
    }

    @Test func merelyOpeningCalculatingAndRenderingATicketNeverStartsAnImageRead() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let probe = try await YearInReviewImageProbe()
        let opening = try await setup.openImages(probe.client)
        defer { opening.close() }
        let model = try #require(opening.model)
        try await model.openPersonalYear()
        let card = try model.openDefaultHistoryCard(.personal)
        _ = try await model.generateTestPreview(cardID: card)
        #expect(model.imageAccess == nil)
        model.closeCard(cardID: card)
        #expect(model.imageAccess != nil)
        #expect(model.imageCatalogForTesting == nil)
        #expect(probe.requests.isEmpty)
    }
}
#endif
