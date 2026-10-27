import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct TimelinePosterMotionTests {
    @Test func reducedMotionUsesTheStaticViewportWithoutParallaxOrOverhang() {
        let motion = TimelinePosterMotion(reduceMotion: true, strength: 0.12, clamp: 26)
        let viewport = CGSize(width: 280, height: 420)
        #expect(!motion.usesScrollGeometry)
        #expect(motion.imageSize(for: viewport) == viewport)
        for position: CGFloat in [-10_000, -200, 0, 200, 10_000] {
            #expect(motion.offset(for: position) == 0)
        }
    }

    @Test func ordinaryMotionKeepsTheSubtleClampedMovementAndEnoughImageOverhang() {
        let motion = TimelinePosterMotion(reduceMotion: false, strength: 0.12, clamp: 26)
        let viewport = CGSize(width: 280, height: 420)
        let image = motion.imageSize(for: viewport)
        #expect(motion.usesScrollGeometry)
        #expect(image.width == viewport.width && image.height == viewport.height + 70)
        #expect(motion.offset(for: 0) == 0)
        #expect(abs(motion.offset(for: 200) + 24) < 0.001)
        #expect(motion.offset(for: -10_000) == 26)
        #expect(motion.offset(for: 10_000) == -26)
        #expect((image.height - viewport.height) / 2 >= 26)
    }

    @Test(arguments: [true, false], [false, true])
    func realNativePosterRequestsUseTheStaticOrMovingImageEnvelope(reduceMotion: Bool, imageFails: Bool) async throws {
        let viewport = CGSize(width: 280, height: 420)
        let motion = TimelinePosterMotion(reduceMotion: reduceMotion, strength: 0.12, clamp: 26)
        let content = TimelinePosterViewport(path: "/local.png", motion: motion)
            .coordinateSpace(name: TimelinePosterCardView.coordinateSpaceName)
        let targets = try await TimelineQualityTestSupport.acceptedImageTargets(content, viewport: viewport, imageFails: imageFails)
        let expected = try #require(PosterImageRequest(
            path: "/local.png", pointSize: motion.imageSize(for: viewport),
            displayScale: 2, fillsBounds: true
        ).target)
        #expect(!targets.isEmpty && targets.allSatisfy { $0 == expected })
    }
}
