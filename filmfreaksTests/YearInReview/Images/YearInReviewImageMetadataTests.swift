import Foundation
import Testing
@testable import filmfreaks

nonisolated struct YearInReviewImageMetadataTests {
    @Test func onlyUsablePositiveMatchingMovieDetailsAdmitCachedBytes() async throws {
        let fixture = YearInReviewImageFixture()
        defer { fixture.dispose() }
        let path = "/scene.jpg"
        let cached = try #require(MovieMetadataPresentation.backdropURL(path: path, width: .w780))
        try await fixture.seed(cached)
        let details = TMDbMovieDetails(id: 17, title: "Test", vote_average: 0, backdrop_path: path)
        let policy = TMDbMetadataCachePolicy.movieDetails
        let missing = try await fixture.read(.backdrop)
        #expect(missing == nil)
        await fixture.store(details)
        let fresh = try await fixture.read(.backdrop)
        #expect(fresh != nil)
        await fixture.store(details, age: policy.freshDuration + 1)
        let stale = try await fixture.read(.backdrop)
        #expect(stale != nil)
        await fixture.store(details, age: policy.staleDuration + 1)
        let expired = try await fixture.read(.backdrop)
        #expect(expired == nil)
        for secondsAhead in [1.0, 60.0] {
            await fixture.store(details, age: -secondsAhead)
            let future = try await fixture.read(.backdrop)
            #expect(future == nil)
        }
        await fixture.store(details, negative: true)
        let negative = try await fixture.read(.backdrop)
        #expect(negative == nil)
        await fixture.store(details, key: 18)
        let mismatch = try await fixture.read(.backdrop, movieID: 18)
        #expect(mismatch == nil)
        await fixture.store(TMDbMovieDetails(id: 0, title: "Test", vote_average: 0, backdrop_path: path), key: 0)
        let nonpositive = try await fixture.read(.backdrop, movieID: 0)
        #expect(nonpositive == nil)
        #expect(await fixture.loads == 0)
    }

    @Test func invalidDetailsStayByteIdenticalAndLocalPosterStillWorks() async throws {
        let fixture = YearInReviewImageFixture()
        defer { fixture.dispose() }
        let path = "/club.jpg"
        let cached = try #require(MovieMetadataPresentation.posterURL(path: path, width: .w342))
        try await fixture.seed(cached)
        let correct = fixture.keyURL(17)
        let bytes = Data("defekter Umschlag".utf8)
        try FileManager.default.createDirectory(at: correct.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try bytes.write(to: correct)
        let noDetails = try await fixture.read(.backdrop)
        let local = try await fixture.read(.poster, path: path)
        #expect(noDetails == nil)
        #expect(local != nil)
        let preserved = try Data(contentsOf: correct)
        #expect(preserved == bytes)

        let details = TMDbMovieDetails(id: 17, title: "Test", vote_average: 0, poster_path: path)
        await fixture.store(details, key: 18)
        let foreign = try Data(contentsOf: fixture.keyURL(18))
        try foreign.write(to: correct)
        let wrongKey = try await fixture.read(.poster)
        #expect(wrongKey == nil)
        let after = try Data(contentsOf: correct)
        #expect(after == foreign)
        await fixture.store(details)
        let fallback = try await fixture.read(.poster, path: "/absent.jpg")
        #expect(fallback != nil)
        #expect(await fixture.loads == 0)
    }

    @Test func declaredPathIsNotAHitAndBestSafeBackdropCanSupplyAnotherWidth() async throws {
        let fixture = YearInReviewImageFixture()
        defer { fixture.dispose() }
        func image(_ path: String, votes: Int) -> TMDbImage {
            TMDbImage(aspect_ratio: nil, height: nil, iso_639_1: nil, file_path: path,
                      vote_average: nil, vote_count: votes, width: nil)
        }
        let images = TMDbMovieImagesResponse(backdrops: [
            image("/bad?escape", votes: 30), image("/small.jpg", votes: 1), image("/best.jpg", votes: 9)
        ], logos: [], posters: [])
        let details = TMDbMovieDetails(id: 17, title: "Test", vote_average: 0,
                                       backdrop_path: "/declared.jpg", images: images)
        await fixture.store(details)
        let cold = try await fixture.read(.backdrop)
        #expect(cold == nil)
        let cached = try #require(MovieMetadataPresentation.backdropURL(path: "/best.jpg", width: .w1280))
        try await fixture.seed(cached)
        let warm = try await fixture.read(.backdrop)
        #expect(warm != nil)
        #expect(await fixture.loads == 0)
    }
}
