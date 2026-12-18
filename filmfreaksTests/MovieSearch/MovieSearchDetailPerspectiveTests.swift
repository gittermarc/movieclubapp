import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchDetailPerspectiveTests {
    private typealias Example = MovieSearchPerspectiveExamples

    @Test func aDelayedDetailCannotRegainPermissionWhenTheSamePersonalFilmReturns() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport)
        defer { window.close() }
        Example.prepare(window.movies, window.users)
        await window.load()
        try await Example.choose(.personal, in: window)
        let model = window.model
        let context = window.collection.actionContext
        let original = try Example.item(model, id: 202)
        let gate = SnapshotBuildTestGate()
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { id in MovieMetadataTestFixtures.makeDetails(id: id) },
            fetchMovieWatchProviders: { _, _ in nil },
            fetchMovieRecommendations: { _, _ in
                await gate.wait()
                return MovieMetadataTestFixtures.makeSearchResponse(
                    results: [MovieMetadataTestFixtures.makeMovieResult(id: 704)]
                )
            },
            now: transport.clock.now
        ))
        let loader = MovieMetadataLoadCoordinator(dependencies: .init(
            repository: repository,
            ingestPopularityFromCredits: { _, _ in Issue.record("The original choice has expired.") }
        ))
        let host = MovieSearchDetailPresentation()
        let authority = model.detailValidity(for: original, context: context)
        host.open(original.result, context: context, focusRecommendations: true,
                  makeCoordinator: { loader }, isCardCurrent: authority)
        let destination = try #require(host.destination)
        let valid = host.validity(for: destination.id)
        #expect(valid())
        let load = Task {
            await loader.loadDetails(for: original.result, effectiveRegionCode: "DE", isCurrent: valid)
        }
        defer { gate.release(); load.cancel() }
        try await dataSafetyEventually("Hold the metadata response in the original perspective.") { gate.isHolding }
        try await Example.choose(.club, in: window)
        #expect(!valid())
        try await Example.choose(.personal, in: window)
        let current = try Example.item(model, id: 202)
        #expect(current.result == original.result)
        #expect(window.collection.isCurrent(context))
        #expect(host.destination?.id == destination.id)
        #expect(!valid())
        gate.release()
        let patch = await load.value
        #expect(patch == nil)
        #expect(loader.details == nil)
        #expect(loader.recommendations.isEmpty)
        host.destination = nil
        host.open(original.result, context: context, focusRecommendations: true,
                  makeCoordinator: { Issue.record("Obsolete card opened."); return loader },
                  isCardCurrent: authority)
        #expect(host.destination == nil)
        #expect(transport.subscriptions.count == 1)
    }

    @Test func aVarietyRoundTripAndAnExpiredPoolRetireCardCallbacks() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport)
        defer { window.close() }
        Example.prepare(window.movies, window.users)
        await window.load()
        try await Example.choose(.personal, in: window)
        let context = window.collection.actionContext
        let model = window.model
        let first = try Example.item(model, id: 202)
        let old = try #require(model.detailValidity(for: first, context: context))
        #expect(old())
        model.toggleClubMode(from: .standard, context: context)
        model.toggleClubMode(from: .explore, context: context)
        #expect(!old())
        #expect(!model.acceptsCard(first, action: .similar, context: context))
        let second = try Example.item(model, id: 202)
        let valid = try #require(model.detailValidity(for: second, context: context))
        let deadline = try #require(window.row?.value?.usableUntil)
        transport.clock.date = deadline
        #expect(valid())
        transport.clock.date = deadline.addingTimeInterval(1)
        #expect(!valid())
        #expect(!model.acceptsCard(second, action: .watched, context: context))
    }
}
