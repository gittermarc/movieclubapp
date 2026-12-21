import Foundation
internal import CoreGraphics
import Testing
@testable import filmfreaks

nonisolated struct YearInReviewImageSpecTests {
    @Test func pathsAreSingleCacheKeys() {
        #expect(YearInReviewImagePath.checked("  /a_b-92.png\n") == "/a_b-92.png")
        #expect(YearInReviewImagePath.checked("film.jpg") == "/film.jpg")
        #expect(YearInReviewImagePath.checked(nil) == nil)
        for invalid in ["", "/", " \n", "//film.jpg", "/../film", "a/b", "/%2f", "a?b", "a#b",
                        "https://image.tmdb.org/t/p/w500/a.jpg", "file:///test", "a\\b", "."] {
            #expect(YearInReviewImagePath.checked(invalid) == nil)
        }
    }

    @Test func croppedTargetsUsePixelBucketsAndDistinctURLFamilies() throws {
        let slot = CGSize(width: 96, height: 96)
        let poster = try #require(YearInReviewImageSpec(kind: .poster, pointSize: slot, displayScale: 2))
        let scene = try #require(YearInReviewImageSpec(kind: .backdrop, pointSize: slot, displayScale: 2))
        let face = try #require(YearInReviewImageSpec(kind: .portrait(personID: 8),
                                                    pointSize: slot, displayScale: 2))
        #expect(poster.target == ImagePixelSize(pixelsWide: 192, pixelsHigh: 288))
        #expect(scene.target == ImagePixelSize(pixelsWide: 342, pixelsHigh: 192))
        #expect(face.target == ImagePixelSize(pixelsWide: 192, pixelsHigh: 288))
        #expect(face != poster)
        let request = PosterImageRequest(path: "/p.jpg", pointSize: slot, displayScale: 2, fillsBounds: true)
        let urls = poster.posterURLs(path: "/p.jpg")
        #expect(urls.first == request.url)
        #expect(urls.count == 4)
        #expect(Set(urls).count == 4)
        let credits = TMDbCredits(cast: [
            TMDbCast(id: 8, name: "Rolle", popularity: nil, character: nil, profile_path: "/f.jpg")
        ], crew: [])
        let details = TMDbMovieDetails(id: 1, title: "Test", vote_average: 0, credits: credits,
                                       backdrop_path: "/b.jpg")
        let backgrounds = try scene.detailURLs(details, excludingPoster: nil)
        let faces = try face.detailURLs(details, excludingPoster: nil)
        #expect(backgrounds.map(\.path) == ["/t/p/w780/b.jpg", "/t/p/w1280/b.jpg",
                                            "/t/p/w300/b.jpg", "/t/p/original/b.jpg"])
        #expect(faces.map(\.path) == ["/t/p/w500/f.jpg", "/t/p/w185/f.jpg", "/t/p/w92/f.jpg"])
    }

    @Test func unusableSizesAndUnidentifiedPeopleNeverFormRequests() {
        let slot = CGSize(width: 120, height: 70)
        #expect(YearInReviewImageSpec(kind: .portrait(personID: 0), pointSize: slot, displayScale: 2) == nil)
        for kind in [YearInReviewImageKind.poster, .backdrop, .portrait(personID: 1)] {
            #expect(YearInReviewImageSpec(kind: kind, pointSize: .zero, displayScale: 2) == nil)
            #expect(YearInReviewImageSpec(kind: kind, pointSize: slot, displayScale: .nan) == nil)
        }
    }
}
