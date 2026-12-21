#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import CoreGraphics
import Testing
@testable import filmfreaks

struct YearInReviewPosterDownloadTests {
    private typealias Request = YearInReviewImageRequest
    private typealias Download = YearInReviewPosterDownload

    @Test func onlyCurrentSafePosterPathsCanCreateARequestWithAnExplicitSize() throws {
        let first = try Request.poster(31)
        let larger = try Request.poster(32, scale: 2)
        let otherPage = try Request.poster(33)
        let unsafe = try Request.poster(34)
        let kind = try #require(YearInReviewImageSpec(
            kind: .backdrop, pointSize: CGSize(width: 64, height: 96), displayScale: 1
        ))
        let backdrop = Request(filmID: first.filmID, spec: kind)
        let offers = Download.offers(in: .init([first, larger, unsafe, backdrop]), missing: [
            first: "/main.jpg", larger: "main.jpg", otherPage: "/elsewhere.jpg",
            unsafe: "/a.jpg?query=1", backdrop: "/scene.jpg"
        ])
        #expect(offers.count == 1)
        let offer = try #require(offers.first)
        let expected = try #require(MovieMetadataPresentation.posterURL(path: "/main.jpg", width: .w185))
        #expect(offer.url == expected)
        #expect(offer.target == larger.spec.target)
        #expect(offer.receivers == [first, larger])
    }

    @Test func matchingUnexpiredLocalDetailsCanProvideTheMissingPathWithoutAnyTransport() async throws {
        let fixture = YearInReviewImageFixture()
        defer { fixture.dispose() }
        let request = try Request.poster(31)
        let row = YearInReviewImageEvidence(filmID: request.filmID, posterPath: nil, tmdbID: 17)
        let details = TMDbMovieDetails(id: 17, title: "Test", vote_average: 0, poster_path: "/local.jpg")
        await fixture.store(details)
        let local = try await fixture.client.lookup(row, request.spec)
        #expect(local.bitmap == nil)
        #expect(local.missingPoster == "/local.jpg")
        await fixture.store(details, age: TMDbMetadataCachePolicy.movieDetails.staleDuration + 1)
        let expired = try await fixture.client.lookup(row, request.spec)
        #expect(expired.missingPoster == nil)
        await fixture.store(details, negative: true)
        let negative = try await fixture.client.lookup(row, request.spec)
        #expect(negative.missingPoster == nil)
        #expect(!fixture.client.supportsPosterRequests)
        #expect(await fixture.loads == 0)
    }

    @Test func evenAnExplicitPosterRequestCannotUseProductionServicesInTests() async throws {
        try #require(DataSafetyRuntime.requiresIsolation)
        let request = try Request.poster(31)
        let offers = Download.offers(in: .init([request]), missing: [request: "/main.jpg"])
        let offer = try #require(offers.first)
        do {
            _ = try await YearInReviewImageClient.production.download(offer)
            Issue.record("Der Live-Adapter muss den Auftrag vor dem Zugriff auf den Cache ablehnen.")
        } catch DataSafetyIsolationError.liveServiceDisabled {
            #expect(!DataSafetyRuntime.allowsLiveServices)
        }
    }
}
#endif
