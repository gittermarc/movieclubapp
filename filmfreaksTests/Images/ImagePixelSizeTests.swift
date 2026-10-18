import Foundation
import Testing
@testable import filmfreaks
internal import CoreGraphics

nonisolated struct ImagePixelSizeTests {
    @Test func physicalSizesAreBucketedWithoutChangingImageScale() throws {
        let first = try #require(ImagePixelSize(pointSize: CGSize(width: 98, height: 147), displayScale: 3))
        let nearby = ImagePixelSize(pointSize: CGSize(width: 98.1, height: 147.1), displayScale: 3)
        #expect(first.width == 320)
        #expect(first.height == 448)
        #expect(nearby == first)
        #expect(ImagePixelSize(pointSize: CGSize(width: 98, height: 147), displayScale: 2) != first)
    }

    @Test func invalidOrUnboundedGeometryCannotCreateAnUnboundedBitmap() {
        #expect(ImagePixelSize(pointSize: CGSize(width: CGFloat.infinity, height: 100), displayScale: 3) == nil)
        #expect(ImagePixelSize(pointSize: CGSize(width: 0, height: 100), displayScale: 3) == nil)
        #expect(ImagePixelSize(pointSize: CGSize(width: 100, height: 100), displayScale: CGFloat.nan) == nil)
        #expect(ImagePixelSize(pixelsWide: Int.max, pixelsHigh: Int.max)?.width == 2_048)
    }

    @Test func posterSourceSizeMatchesPhysicalDisplayNeedsAndNormalizesItsPath() {
        let small = PosterImageRequest(path: "poster.png", pointSize: CGSize(width: 48, height: 72), displayScale: 3)
        let hero = PosterImageRequest(path: "/poster.png", pointSize: CGSize(width: 98, height: 147), displayScale: 3)
        #expect(small.url?.absoluteString == "https://image.tmdb.org/t/p/w185/poster.png")
        #expect(hero.url?.absoluteString == "https://image.tmdb.org/t/p/w342/poster.png")
        #expect(PosterImageRequest(path: "  ", pointSize: CGSize(width: 98, height: 147), displayScale: 3).url == nil)
    }

    @Test func preparationFitsBothAxesAndRejectsCorruptData() async throws {
        let target = try #require(ImagePixelSize(pixelsWide: 32, pixelsHigh: 32))
        let result = try await ImagePreparationWorker.shared.prepare(ImageArtworkTestSupport.png, target: target)
        #expect(result.image.width <= target.width)
        #expect(result.image.height <= target.height)
        #expect(abs(Double(result.image.width) / Double(result.image.height) - 2.0 / 3.0) < 0.05)
        #expect(result.byteCost == result.image.bytesPerRow * result.image.height)
        await #expect(throws: URLError.self) {
            try await ImagePreparationWorker.shared.prepare(Data([0, 1, 2]), target: target)
        }
    }
}
