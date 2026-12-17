import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchDetailPresentationTests {
    private typealias Source = MovieSearchLifecycleTestSupport

    @Test func firstRenderAndReopeningTheSameFilmHaveSeparateLifetimes() throws {
        let host = MovieSearchDetailPresentation()
        let context = MovieSearchCollection(context: Source.context()).actionContext
        let movie = Source.result(id: 42)
        host.open(movie, context: context, focusRecommendations: true, makeCoordinator: nil)
        let first = try #require(host.destination)
        let isFirst = host.validity(for: first.id)
        #expect(isFirst())
        #expect(first.context == context)
        #expect(first.focusRecommendations)
        host.open(movie, context: context, focusRecommendations: false, makeCoordinator: {
            Issue.record("An active detail must not start another load.")
            return Self.unusedCoordinator()
        })
        #expect(host.destination?.id == first.id)
        host.destination = nil
        #expect(!isFirst())
        host.open(movie, context: context, focusRecommendations: false, makeCoordinator: nil)
        let second = try #require(host.destination)
        let isSecond = host.validity(for: second.id)
        #expect(second.id != first.id)
        #expect(!second.focusRecommendations)
        #expect(isSecond())
        #expect(!isFirst())
        #expect(host.destination?.id == second.id)
    }

    @Test func aPendingCallbackDoesNotKeepTheSearchHostAlive() throws {
        var host: MovieSearchDetailPresentation? = MovieSearchDetailPresentation()
        let context = MovieSearchCollection(context: Source.context()).actionContext
        host?.open(Source.result(id: 70), context: context, focusRecommendations: true, makeCoordinator: nil)
        let target = try #require(host?.destination)
        let callback = host?.validity(for: target.id)
        let isCurrent = try #require(callback)
        #expect(isCurrent())
        host = nil
        #expect(!isCurrent())
    }

    #if DEBUG
    @Test func ordinarySearchUsesItsOwnLocalDetails() async throws {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        let model = AppShellUITestSearch.makeModel(movies: [], backlog: [])
        let make = try #require(model.dependencies.makeSearchMetadata)
        let host = MovieSearchDetailPresentation()
        let context = MovieSearchCollection(context: Source.context()).actionContext
        let page = try await model.dependencies.searchMoviesPaged("New York", 1)
        let result = try #require(page.results.first)
        host.open(result, context: context, focusRecommendations: false, makeCoordinator: make)
        let destination = try #require(host.destination)
        let loader = try #require(destination.coordinator)
        let valid = host.validity(for: destination.id)
        _ = await loader.loadDetails(for: result, effectiveRegionCode: "DE", isCurrent: valid)
        #expect(loader.details?.id == result.id)
        #expect(loader.details?.title == result.title)
        #expect(loader.recommendations.isEmpty)
        #expect(loader.detailsError == nil)
        host.destination = nil
        #expect(!valid())
    }
    #endif

    private static func unusedCoordinator() -> MovieMetadataLoadCoordinator {
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { _ in throw TMDbError.requestFailed },
            fetchMovieWatchProviders: { _, _ in nil },
            now: { Date(timeIntervalSince1970: 1_700_000_000) }
        ))
        return MovieMetadataLoadCoordinator(dependencies: .init(
            repository: repository, ingestPopularityFromCredits: { _, _ in }
        ))
    }
}
