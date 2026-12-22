#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct YearInReviewTicketArtworkTests {
    private typealias Ticket = YearInReviewTicketLayout
    private typealias Probe = YearInReviewInkProbe

    @Test func cinemaAndTiltedFlutUseDistinctArtworkWithIdenticalFullText() async throws {
        try await checkMotifs(.card)
        try await checkMotifs(.story)
    }

    private func checkMotifs(_ geometry: YearInReviewCardGeometry) async throws {
        let cover = try await isolatedCover()
        let fixture = try YearInReviewCardFixture()
        let originals = try [fixture.clubEditor(), fixture.ownEditor()]
        for var editor in originals {
            editor.set(.title, enabled: true)
            try #require(editor.isSelected(.title))
            let content = editor.content
            let expected = YearInReviewCardText.plainText(for: content)
            let motifs: [PreparedImageBitmap?] = [nil, cover]
            for motif in motifs {
                let showPoster = motif != nil
                let layout = try Ticket.make(for: content, hasCover: showPoster, geometry: geometry)
                let preview = try await YearInReviewPreviewRenderer.local.preview(
                    content, version: .current, cover: motif, geometry: geometry
                )
                #expect(preview.geometry == geometry)
                #expect(preview.text.utf8.elementsEqual(expected.utf8))
                #expect(preview.hasCover == showPoster)
                let decoded = try YearInReviewPNGProbe.decode(preview.png, geometry: geometry)
                let sample = Probe(image: decoded, layout: layout)
                let probe = try #require(sample)
                let wrongGeometry: YearInReviewCardGeometry = geometry == .card ? .story : .card
                let wrong = try Ticket.make(for: content, hasCover: showPoster, geometry: wrongGeometry)
                let mismatch = Probe(image: decoded, layout: wrong)
                #expect(mismatch == nil)
                #expect(probe.contrast >= 7)
                #expect(probe.hasContent(highlights: 3))
                for line in layout.placements { #expect(probe.hasText(in: line.frame)) }
                try checkArtwork(decoded, layout)
            }
        }
    }

    @Test func vividStockFailsWithoutTextAndLosingOneTitleFailsInBothDesigns() async throws {
        try await checkMissingText(.card)
        try await checkMissingText(.story)
    }

    private func checkMissingText(_ geometry: YearInReviewCardGeometry) async throws {
        let cover = try await isolatedCover()
        var editor = try YearInReviewCardFixture().ownEditor()
        editor.set(.title, enabled: true)
        try #require(editor.isSelected(.title))
        for poster in [false, true] {
            let layout = try Ticket.make(for: editor.content, hasCover: poster, geometry: geometry)
            let artwork: PreparedImageBitmap
            if poster { artwork = cover } else { artwork = try YearInReviewRasterWorker.cinema() }
            let stock = try #require(Probe.context(geometry))
            try YearInReviewTicketDrawing.stock(layout, in: stock, artwork: artwork.image)
            let image = try #require(stock.makeImage())
            try checkArtwork(image, layout)
            let empty = try #require(Probe(image: image, layout: layout))
            #expect(empty.hasOpaqueSamples && empty.backgroundSamples > 3000 && empty.creamSamples > 80)
            #expect(!empty.hasContent(highlights: 3))
            let canvas = try #require(Probe.context(geometry))
            try YearInReviewTicketDrawing.draw(layout, in: canvas, artwork: artwork.image)
            let missing = layout.placements.filter { $0.role == .value(2) }
            try #require(missing.count == 1)
            let title = missing[0].frame
            canvas.setFillColor(YearInReviewTicketInk(personal: true).cream)
            canvas.fill(CGRect(x: title.minX, y: geometry.bounds.maxY - title.maxY,
                               width: title.width, height: title.height))
            let partial = try #require(canvas.makeImage())
            let probe = try #require(Probe(image: partial, layout: layout))
            #expect(!probe.hasText(in: title))
            #expect(!probe.hasContent(highlights: 3))
            for line in layout.placements where line.role != .value(2) {
                #expect(probe.hasText(in: line.frame))
            }
        }
    }

    @Test func coverPixelsWithoutASelectedTitleCannotReachTheRaster() async throws {
        let cover = try await isolatedCover()
        let editor = try YearInReviewCardFixture().clubEditor()
        try #require(!editor.isSelected(.title))
        for geometry in YearInReviewCardGeometry.allCases {
            do {
                _ = try await YearInReviewPreviewRenderer.local.render(
                    editor.content, .current, cover: cover, geometry: geometry
                )
                Issue.record("Ein nicht ausgewählter Titel hat ein Cover erhalten.")
            } catch let reason as YearInReviewPreviewError {
                #expect(reason == .coverUnavailable)
            }
        }
    }

    private func isolatedCover() async throws -> PreparedImageBitmap {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let size = try #require(ImagePixelSize(pixelsWide: 480, pixelsHigh: 720))
        return try await ShellYearPoster.tide.render(size)
    }

    private func checkArtwork(_ image: CGImage, _ layout: Ticket) throws {
        let geometry = layout.geometry
        try #require(geometry.matches(image))
        let actual = try #require(Probe.context(geometry))
        actual.draw(image, in: geometry.bounds)
        let raw = try #require(actual.data)
        let bytes = raw.assumingMemoryBound(to: UInt8.self)
        defer { withExtendedLifetime(actual) {} }
        func pixel(_ x: Int, _ y: Int) -> (r: Int, g: Int, b: Int) {
            let offset = y * geometry.bytesPerRow + x * 4
            return (Int(bytes[offset]), Int(bytes[offset + 1]), Int(bytes[offset + 2]))
        }
        let top = Int(layout.stage.panel.minY)
        if geometry == .story {
            let reel = pixel(540, 70)
            let star = pixel(540, 1826)
            for (red, green, blue) in [reel, star] {
                if layout.personal {
                    #expect(red < 145 && green > 215 && blue > 200)
                } else {
                    #expect(red > 240 && green > 165 && blue < 120)
                }
            }
        }
        if let frame = layout.stage.cover {
            // Local Flut has warm sky above a dark teal footer. The ivory
            // border is rotated, so opposite edges have different x positions.
            let sky = pixel(Int(frame.midX) - 74, Int(frame.minY) + 55)
            let base = pixel(Int(frame.midX) - 20, Int(frame.maxY) - 25)
            #expect(sky.r > 210 && sky.g < 160 && sky.b < 130)
            #expect(base.r < 30 && base.g > 35 && base.b > 45)
            let left = Int(frame.minX)
            let y = Int(frame.maxY) - 53
            let edge = left - (geometry == .story ? 14 : 9)
            let rim = pixel(edge, y)
            #expect(rim.r > 235 && rim.g > 220 && rim.b > 185)
            #expect(pixel(edge, Int(frame.minY) + 53).r < 185)
        } else if geometry == .story {
            let curtain = pixel(6, top + 235)
            let sky = pixel(883, top + 388)
            let seats = pixel(387, top + 496)
            #expect(curtain.r > 150 && curtain.g < 110 && curtain.b < 80)
            #expect(sky.r > 205 && sky.g > 135 && sky.b < 150)
            #expect(seats.r < 70 && seats.g < 80 && seats.b < 95)
        } else {
            let curtain = pixel(69, top + 207)
            let lamp = pixel(24, top + 242)
            let seats = pixel(405, top + 438)
            #expect(curtain.r > 150 && curtain.g < 110 && curtain.b < 80)
            #expect(lamp.r > 205 && lamp.g > 135 && lamp.b < 150)
            #expect(seats.r < 70 && seats.g < 80 && seats.b < 95)
        }
    }
}
#endif
