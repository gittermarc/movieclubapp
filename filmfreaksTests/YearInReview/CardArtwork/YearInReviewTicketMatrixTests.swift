#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
@testable import filmfreaks

/// Exercise the whole PNG path for every permitted set. No source path
/// enters this renderer. The separate admission tests own that boundary.
@MainActor
@Suite(.serialized)
struct YearInReviewTicketMatrixTests {
    @Test(arguments: [false, true])
    func decodedInkAndReadbackMatchAllTwentyTwoVariantsPerPerspective(personal: Bool) async throws {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        let fixture = try YearInReviewCardFixture()
        let editor = try (personal ? fixture.ownEditor() : fixture.clubEditor())
        let size = try #require(ImagePixelSize(pixelsWide: 480, pixelsHigh: 720))
        let cover = try await ShellYearPoster.tide.render(size)
        var verified = 0
        for mask in 0..<15 {
            var choice = editor
            let options = YearInReviewCardOption.allCases
            for option in options { choice.set(option, enabled: false) }
            for (index, option) in options.enumerated() where mask & (1 << index) != 0 {
                choice.set(option, enabled: true)
            }
            let content = choice.content
            try #require(content.highlights.count == mask.nonzeroBitCount)
            try await verify(content, cover: nil)
            verified += 1
            if choice.isSelected(.title) {
                try await verify(content, cover: cover)
                verified += 1
            }
        }
        #expect(verified == 22)
    }

    private func verify(_ content: YearInReviewCardContent, cover: PreparedImageBitmap?) async throws {
        let renderer = YearInReviewPreviewRenderer.local
        let image = try await renderer.preview(content, version: .current, cover: cover)
        #expect(image.hasCover == (cover != nil))
        #expect(image.text == YearInReviewCardText.plainText(for: content))
        try autoreleasepool {
            let layout = try YearInReviewTicketLayout.make(for: content, hasCover: cover != nil)
            let decoded = try YearInReviewPNGProbe.decode(image.png)
            let ink = try #require(YearInReviewInkProbe(image: decoded, layout: layout))
            #expect(ink.hasContent(highlights: content.highlights.count))
            #expect(ink.contrast >= 7)
            for item in layout.placements { #expect(ink.hasText(in: item.frame)) }
        }
    }
}
#endif
