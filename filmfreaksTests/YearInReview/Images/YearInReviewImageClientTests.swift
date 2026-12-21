import Foundation
internal import CoreGraphics
import Testing
@testable import filmfreaks

nonisolated struct YearInReviewImageClientTests {
    @Test func coldAndWarmPosterUseNoTransportEvenWhenOnlyAnotherWidthExists() async throws {
        let fixture = YearInReviewImageFixture()
        defer { fixture.dispose() }
        let path = "/club.jpg"
        let cold = try await fixture.read(.poster, path: path)
        #expect(cold == nil)
        #expect(await fixture.loads == 0)
        #expect(!FileManager.default.fileExists(atPath: fixture.root.path))

        let cached = try #require(MovieMetadataPresentation.posterURL(path: path, width: .w500))
        try await fixture.seed(cached)
        let warm = try await fixture.read(.poster, path: path, movieID: nil)
        let bitmap = try #require(warm)
        #expect(bitmap.image.width == 64)
        #expect(bitmap.image.height == 96)
        #expect(await fixture.loads == 0)
    }

    @Test func corruptPreferredBytesAreAMissAndDoNotPreventAUsableFallback() async throws {
        let fixture = YearInReviewImageFixture()
        defer { fixture.dispose() }
        let path = "/club.jpg"
        let preferred = try #require(MovieMetadataPresentation.posterURL(path: path, width: .w92))
        let other = try #require(MovieMetadataPresentation.posterURL(path: path, width: .w185))
        try await fixture.seed(preferred, bytes: Data("kein Bild".utf8))
        let unavailable = try await fixture.read(.poster, path: path)
        #expect(unavailable == nil)
        try await fixture.seed(other)
        let available = try await fixture.read(.poster, path: path)
        #expect(available != nil)
        #expect(await fixture.loads == 0)
    }

    @Test func portraitNeedsLocalAndCachedCreditForTheExactSameID() async throws {
        let fixture = YearInReviewImageFixture()
        defer { fixture.dispose() }
        let path = "/face.jpg"
        let credits = TMDbCredits(cast: [
            TMDbCast(id: 5, name: "Jan", popularity: nil, character: nil, profile_path: nil),
            TMDbCast(id: 6, name: "Jan", popularity: nil, character: nil, profile_path: path)
        ], crew: [])
        await fixture.store(TMDbMovieDetails(id: 17, title: "Test", vote_average: 0, credits: credits))
        let cached = try #require(MovieMetadataPresentation.imageURL(path: path, width: .w185))
        try await fixture.seed(cached)
        let noLocalCredit = try await fixture.read(.portrait(personID: 6), castIDs: [5])
        let missingPath = try await fixture.read(.portrait(personID: 5), castIDs: [5, 6])
        let notInCast = try await fixture.read(.portrait(personID: 7), castIDs: [7])
        let authorized = try await fixture.read(.portrait(personID: 6), castIDs: [5, 6])
        #expect(noLocalCredit == nil)
        #expect(missingPath == nil)
        #expect(notInCast == nil)
        #expect(authorized != nil)
        #expect(await fixture.loads == 0)
    }

    @Test func isolatedHostCannotResolveProductionCaches() async throws {
        try #require(DataSafetyRuntime.requiresIsolation)
        let spec = try #require(YearInReviewImageSpec(
            kind: .poster, pointSize: CGSize(width: 64, height: 96), displayScale: 1
        ))
        let row = YearInReviewImageEvidence(filmID: UUID(), posterPath: "/p.jpg", tmdbID: 17)
        let guarded = try await YearInReviewImageClient.production.load(row, spec)
        let empty = try await YearInReviewImageClient.empty.load(row, spec)
        #expect(guarded == nil)
        #expect(empty == nil)
    }
}
