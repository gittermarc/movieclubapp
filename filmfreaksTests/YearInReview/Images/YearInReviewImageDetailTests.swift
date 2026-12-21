#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import CoreGraphics
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewImageDetailTests {
    @Test func oneFilmAllowsItsActualCastAndBackgroundButNeverAnUncreditedPortrait() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let fixture = YearInReviewImageFixture()
        defer { fixture.dispose() }
        let filmID = YearInReviewHistory.id(13)
        let index = try #require(setup.movies.movies.firstIndex { $0.id == filmID })
        var film = setup.movies.movies[index]
        film.tmdbId = 17
        film.cast = [CastMember(personId: 5, name: "Liv")]
        setup.movies.movies[index] = film

        let cast = [5, 6].map { id in
            TMDbCast(id: id, name: "Liv", popularity: nil, character: nil, profile_path: "/face.jpg")
        }
        let details = TMDbMovieDetails(id: 17, title: "Lokal", vote_average: 0,
                                       credits: TMDbCredits(cast: cast, crew: []), backdrop_path: "/scene.jpg")
        await fixture.store(details)
        let portraitURL = try #require(MovieMetadataPresentation.imageURL(path: "/face.jpg", width: .w185))
        let backdropURL = try #require(MovieMetadataPresentation.backdropURL(path: "/scene.jpg", width: .w780))
        try await fixture.seed(portraitURL)
        try await fixture.seed(backdropURL)

        func request(_ kind: YearInReviewImageKind) throws -> YearInReviewImageRequest {
            let spec = try #require(YearInReviewImageSpec(
                kind: kind, pointSize: CGSize(width: 64, height: 64), displayScale: 1
            ))
            return YearInReviewImageRequest(filmID: filmID, spec: spec)
        }
        let frame = try request(.backdrop)
        let credited = try request(.portrait(personID: 5))
        let uncredited = try request(.portrait(personID: 6))
        let opening = try await setup.openImages(fixture.client)
        defer { opening.close() }
        let model = try #require(opening.model)
        let ticket = try model.startImages([frame], next: .init([credited, uncredited], month: 3))
        try await model.waitForImages()
        #expect(model.imageState(for: frame, ticket: ticket).bitmap != nil)
        #expect(model.imageState(for: credited, in: .next, ticket: ticket).bitmap != nil)
        #expect(model.imageState(for: uncredited, in: .next, ticket: ticket).isHidden)
        #expect(model.imageState(for: credited, ticket: ticket).isHidden)
        #expect(await fixture.loads == 0)
    }
}
#endif
