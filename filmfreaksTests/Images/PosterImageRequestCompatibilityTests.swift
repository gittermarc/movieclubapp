import Foundation
import Testing
@testable import filmfreaks
internal import CoreGraphics

nonisolated struct PosterImageRequestCompatibilityTests {
    @Test func oldTMDbURLsSelectTheSameVariantAsPathsAndLocalURLsStayInjectable() throws {
        let size = CGSize(width: 34, height: 50)
        let path = PosterImageRequest(path: "/poster.png", pointSize: size, displayScale: 3)
        let legacy = PosterImageRequest(posterURL: URL(string: "https://image.tmdb.org/t/p/w500/poster.png"),
                                        pointSize: size, displayScale: 3)
        #expect(legacy.url == path.url)
        #expect(legacy.target == path.target)
        let local = PosterImageRequest(posterURL: ImageArtworkTestSupport.url, pointSize: size, displayScale: 3)
        #expect(local.url == ImageArtworkTestSupport.url)
        #expect(local.target == path.target)
    }

    @Test func subpixelLayoutJitterDoesNotCreateNewGridVariants() {
        let first = PosterImageRequest(path: "/grid.png", pointSize: CGSize(width: 140, height: 210), displayScale: 3)
        let nearby = PosterImageRequest(path: "/grid.png", pointSize: CGSize(width: 140.1, height: 210.15), displayScale: 3)
        let rotated = PosterImageRequest(path: "/grid.png", pointSize: CGSize(width: 180, height: 270), displayScale: 3)
        #expect(first.target == nearby.target)
        #expect(first.url == nearby.url)
        #expect(first.target != rotated.target)
    }

    @Test(arguments: [CGSize(width: 32, height: 32), CGSize(width: 32, height: 72)])
    func croppedPosterPreparationCoversTheRealSlotWithoutChangingTheFitContract(size: CGSize) async throws {
        let fit = PosterImageRequest(path: "/crop.png", pointSize: size, displayScale: 1)
        let fill = PosterImageRequest(path: "/crop.png", pointSize: size, displayScale: 1, fillsBounds: true)
        let target = try #require(fill.target)
        let bitmap = try await ImagePreparationWorker.shared.prepare(ImageArtworkTestSupport.png, target: target)
        #expect(CGFloat(bitmap.image.width) >= size.width)
        #expect(CGFloat(bitmap.image.height) >= size.height)
        #expect(fit.target == ImagePixelSize(pointSize: size, displayScale: 1))
    }
}
