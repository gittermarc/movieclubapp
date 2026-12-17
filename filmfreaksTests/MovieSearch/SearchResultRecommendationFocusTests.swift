import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct SearchResultRecommendationFocusTests {
    @Test func normalDetailAndUnrelatedMoviesCannotClaimTheJump() {
        var normal = SearchResultRecommendationFocus()
        normal.finishLoading(for: 42)
        let ordinary = normal.consume(for: 42, isCurrent: true)
        #expect(!ordinary)
        #expect(!normal.hasLoaded)

        var focus = SearchResultRecommendationFocus(target: 42)
        focus.finishLoading(for: 70)
        #expect(!focus.hasLoaded)
        let beforeLoad = focus.consume(for: 42, isCurrent: true)
        #expect(!beforeLoad)
        focus.finishLoading(for: 42)
        let wrongMovie = focus.consume(for: 70, isCurrent: true)
        let original = focus.consume(for: 42, isCurrent: true)
        #expect(!wrongMovie)
        #expect(original)
        focus.finishLoading(for: 42)
        let revalidated = focus.consume(for: 42, isCurrent: true)
        #expect(!revalidated)
    }

    @Test func manualNavigationOrDismissalCancelsOnlyTheJump() {
        var manual = SearchResultRecommendationFocus(target: 42)
        manual.cancelScroll()
        manual.finishLoading(for: 42)
        #expect(manual.hasLoaded)
        let afterScroll = manual.consume(for: 42, isCurrent: true)
        #expect(!afterScroll)

        var closed = SearchResultRecommendationFocus(target: 42)
        closed.finishLoading(for: 42)
        let stale = closed.consume(for: 42, isCurrent: false)
        let reopened = closed.consume(for: 42, isCurrent: true)
        #expect(!stale)
        #expect(!reopened)
    }

    @Test func replacedSheetRejectsDelayedMetadataAndActionsInTheSameGroup() async throws {
        try #require(DataSafetyRuntime.requiresIsolation)
        let gate = SnapshotBuildTestGate()
        let probe = MovieMetadataRepositoryProbe()
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { id in MovieMetadataTestFixtures.makeDetails(id: id) },
            fetchMovieWatchProviders: { _, _ in nil },
            fetchMovieRecommendations: { _, _ in
                await probe.recordRecommendations()
                await gate.wait()
                return MovieMetadataTestFixtures.makeSearchResponse(
                    results: [MovieMetadataTestFixtures.makeMovieResult(id: 70)]
                )
            },
            now: { Date(timeIntervalSince1970: 1_700_000_000) }
        ))
        let coordinator = MovieMetadataLoadCoordinator(dependencies: .init(
            repository: repository,
            ingestPopularityFromCredits: { _, _ in Issue.record("Stale metadata was ingested.") }
        ))
        let context = MovieSearchLifecycleTestSupport.context()
        let collection = MovieSearchCollection(context: context, onAdd: { _, _ in
            Issue.record("The original sheet no longer owns its action.")
            return nil
        })
        let result = MovieMetadataTestFixtures.makeMovieResult(id: 42)
        let host = MovieSearchDetailPresentation()
        host.open(result, context: collection.actionContext, focusRecommendations: true,
                  makeCoordinator: { coordinator })
        let original = try #require(host.destination)
        let detail = SearchResultDetailView(
            result: result, collection: collection, context: context, loadCoordinator: coordinator,
            focusRecommendations: true, isCurrentDestination: host.validity(for: original.id)
        )
        let load = Task {
            await coordinator.loadDetails(for: result, effectiveRegionCode: "DE", isCurrent: { detail.isCurrentContext })
        }
        defer { gate.release(); load.cancel() }
        try await dataSafetyEventually("Wait until the ordinary detail request is in flight.") { gate.isHolding }
        host.destination = nil
        host.open(result, context: collection.actionContext, focusRecommendations: false, makeCoordinator: nil)
        let replacement = try #require(host.destination)
        #expect(replacement.id != original.id)
        #expect(!detail.isCurrentContext)
        #expect(collection.currentContext == context)
        let rejected = detail.addMetadataMovieToBacklog(MovieMetadataTestFixtures.makeCompleteMovie())
        #expect(rejected == nil)
        gate.release()
        let patch = await load.value
        let requests = await probe.recommendationsCount()
        #expect(requests == 1)
        #expect(patch == nil)
        #expect(coordinator.details == nil)
        #expect(coordinator.recommendations.isEmpty)
    }
}
