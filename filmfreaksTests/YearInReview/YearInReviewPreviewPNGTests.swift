#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
@testable import filmfreaks

@Suite(.serialized)
@MainActor
struct YearInReviewPreviewPNGTests {
    @Test func clubRendersBaseDefaultAndFullCardsForFiveFilms() async throws {
        try requireIsolation()
        let editor = try YearInReviewCardFixture().clubEditor()
        try await checkVariants(editor, personal: false)
    }

    @Test func personalRendersBaseDefaultAndFullCardsForFourFilms() async throws {
        try requireIsolation()
        let editor = try YearInReviewCardFixture().ownEditor()
        try await checkVariants(editor, personal: true)
    }

    @Test func solidOpaquePNGPassesFormatChecksButFailsContentChecks() throws {
        try requireIsolation()
        for geometry in YearInReviewCardGeometry.allCases {
            try checkBlank(geometry)
        }
    }

    private func checkBlank(_ geometry: YearInReviewCardGeometry) throws {
        let png = try YearInReviewPNGProbe.blankPNG(geometry: geometry)
        let image = try YearInReviewPNGProbe.decode(png, geometry: geometry)
        var editor = try YearInReviewCardFixture().clubEditor()
        editor.set(.month, enabled: false)
        editor.set(.genre, enabled: false)
        let layout = try YearInReviewTicketLayout.make(for: editor.content, geometry: geometry)
        let sample = YearInReviewInkProbe(image: image, layout: layout)
        let result = try #require(sample)
        #expect(result.hasOpaqueSamples)
        #expect(result.backgroundSamples > 3000)
        #expect(result.headerRows == 0)
        #expect(result.countRows == 0)
        #expect(!result.hasContent(highlights: 0))
    }

    @Test func textMetadataCannotReachTheStoredPreviewOrPassTheIndependentProbe() async throws {
        try requireIsolation()
        for geometry in YearInReviewCardGeometry.allCases {
            try await checkMetadata(geometry)
        }
    }

    private func checkMetadata(_ geometry: YearInReviewCardGeometry) async throws {
        let source = try YearInReviewPNGProbe.blankPNG(geometry: geometry)
        try #require(source.count > 46)
        // A complete tEXt chunk, including a valid CRC, inserted before the first IDAT.
        let payload = Array("tEXtComment\0PRIVATE".utf8)
        let comment: [UInt8] = [0, 0, 0, 15] + payload + [127, 169, 185, 125]
        var annotated = source
        annotated.insert(contentsOf: comment, at: 46)
        do {
            _ = try YearInReviewPNGProbe.decode(annotated, geometry: geometry)
            Issue.record("Die unabhängige Prüfung hat Textmetadaten zugelassen.")
        } catch let reason as YearInReviewPNGProbe.Failure {
            #expect(reason == .metadata)
        }
        do {
            _ = try await YearInReviewRasterWorker.shared.decode(annotated, geometry: geometry)
            Issue.record("Ein fremder Textblock hat die Vorschaugrenze passiert.")
        } catch let reason as YearInReviewPreviewError {
            #expect(reason == .unavailable)
        }
        // This is the same compressed image, never an independent second drawing.
        let cleaned = try YearInReviewCardPNG.fromLocalRaster(annotated, geometry: geometry)
        #expect(cleaned == source)
        _ = try YearInReviewPNGProbe.decode(cleaned, geometry: geometry)
    }

    @Test func truncatedOrAnimatedDataCannotBecomeAStillCard() throws {
        try requireIsolation()
        for geometry in YearInReviewCardGeometry.allCases {
            try checkInvalid(geometry)
        }
    }

    private func checkInvalid(_ geometry: YearInReviewCardGeometry) throws {
        let png = try YearInReviewPNGProbe.blankPNG(geometry: geometry)
        try #require(png.count > 46)
        var animated = png
        let control: [UInt8] = [0, 0, 0, 8, 97, 99, 84, 76, 0, 0, 0, 1, 0, 0, 0, 0, 180, 45, 233, 160]
        animated.insert(contentsOf: control, at: 46)
        var invalidLength = png
        invalidLength[46] = 255
        for data in [Data(png.dropLast()), animated, invalidLength] {
            do {
                _ = try YearInReviewCardPNG.fromLocalRaster(data, geometry: geometry)
                Issue.record("Unvollständige oder animierte Rasterdaten wurden angenommen.")
            } catch let reason as YearInReviewPreviewError {
                #expect(reason == .unavailable)
            }
        }
    }

    private func checkVariants(_ original: YearInReviewCardEditor, personal: Bool) async throws {
        let month = YearInReviewCardHighlight.month(number: 3, filmCount: 3)
        let genre = YearInReviewCardHighlight.genre(name: "Thriller", filmCount: 3)
        #expect(original.content.filmCount == (personal ? 4 : 5))
        #expect(original.content.highlights == [month, genre])
        let initial = try await checkPNG(original.content, personal: personal, highlights: 2)

        var editor = original
        editor.set(.month, enabled: false)
        editor.set(.genre, enabled: false)
        #expect(editor.content.highlights.isEmpty)
        let bare = try await checkPNG(editor.content, personal: personal, highlights: 0)

        editor.set(.month, enabled: true)
        editor.set(.average, enabled: true)
        editor.set(.title, enabled: true)
        let average = YearInReviewCardHighlight.average(
            value: personal ? 23.0 / 3.0 : 8.625, numericCount: personal ? 3 : 8, filmCount: 3)
        #expect(editor.content.highlights == [month, average, .title("Flut")])
        let full = try await checkPNG(editor.content, personal: personal, highlights: 3)
        #expect(bare.differsFrom(initial))
        #expect(bare.differsFrom(full))
        #expect(initial.differsFrom(full))
    }

    private func checkPNG(_ content: YearInReviewCardContent, personal: Bool, highlights: Int) async throws
        -> YearInReviewInkProbe {
        let bytes = try await YearInReviewPreviewRenderer.local.render(content, .current, geometry: .card)
        let image = try YearInReviewPNGProbe.decode(bytes, geometry: .card)
        let expected = try YearInReviewTicketLayout.make(for: content, geometry: .card)
        #expect(expected.personal == personal)
        let sample = YearInReviewInkProbe(image: image, layout: expected)
        let result = try #require(sample)
        #expect(result.hasOpaqueSamples)
        #expect(result.contrast >= 7)
        #expect(result.hasContent(highlights: highlights))
        for line in expected.placements {
            #expect(result.hasText(in: line.frame))
        }
        return result
    }

    private func requireIsolation() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
    }
}
#endif
