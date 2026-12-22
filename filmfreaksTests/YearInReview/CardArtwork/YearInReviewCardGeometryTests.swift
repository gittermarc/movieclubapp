#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct YearInReviewCardGeometryTests {
    private typealias Geometry = YearInReviewCardGeometry

    @Test func fixedSizesOwnTheirLimitsAndTextInsets() {
        #expect(Geometry.allCases == [.card, .story])
        #expect(Geometry.card.bounds == CGRect(x: 0, y: 0, width: 1080, height: 1350))
        #expect(Geometry.story.bounds == CGRect(x: 0, y: 0, width: 1080, height: 1920))
        // Keep both the numeric context and the exact comparison outside the macro.
        checkRatio(.card, expected: 0.8, across: 4, down: 5)
        checkRatio(.story, expected: 0.5625, across: 9, down: 16)
        #expect(Geometry.card.safeArea == CGRect(x: 86, y: 66, width: 908, height: 1172))
        #expect(Geometry.story.safeArea == CGRect(x: 86, y: 240, width: 908, height: 1420))
        #expect(Geometry.card.bitmapBytes == 5_832_000)
        #expect(Geometry.story.bitmapBytes == 8_294_400)
        #expect(Geometry.card.maxPNGBytes == 7_290_000)
        #expect(Geometry.story.maxPNGBytes == 10_368_000)
        #expect(YearInReviewPreviewVersion.current.format == 1)
    }

    private func checkRatio(_ geometry: Geometry, expected: CGFloat, across: Int, down: Int) {
        let actual: CGFloat = geometry.aspectRatio
        let matches = actual == expected
        #expect(matches, "\(geometry.rawValue) · \(actual) statt \(expected)")
        let horizontal = geometry.width * down
        let vertical = geometry.height * across
        #expect(horizontal == vertical)
    }

    @Test func correctPixelsForTheOtherRequestAreRefusedBeforePreviewAndSharing() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let card = try model.chooseHistoryCardExtras(.club)
        let editor = try #require(model.cardEditor)
        for expected in Geometry.allCases {
            model.setCardGeometry(expected, cardID: card)
            let other: Geometry = expected == .card ? .story : .card
            let bytes = try await YearInReviewPreviewRenderer.local.render(editor.content, .current, geometry: other)
            try YearInReviewCardPNG.checkForPreview(bytes, geometry: other)
            _ = try YearInReviewPNGProbe.decode(bytes, geometry: other)
            try await reject(bytes, as: expected)
            let mismatch = YearInReviewPreviewRenderer { _, _, _, _ in bytes }
            model.configurePreview(mismatch)
            model.requestPreview(cardID: card)
            let job = try #require(model.previewTask)
            await job.value
            guard case .failed(.unavailable) = model.cardPreview else {
                Issue.record("Ein gültiges Bild im jeweils anderen Format wurde nicht abgewiesen.")
                return
            }
            #expect(model.previewControls(cardID: card).sharing == nil)
            #expect(model.cardEditor == editor && model.cardGeometry == expected)
            model.configurePreview(.local)
            model.expectIdlePreview()
            let success = try await model.generateTestPreview(cardID: card)
            #expect(success.geometry == expected && success.png != bytes)
            #expect(success.text == YearInReviewCardText.plainText(for: editor.content))
        }
    }

    @Test func wrongAspectRatioEmptyOrExcessiveDataNeverReachesTheBitmap() async throws {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        let square = try YearInReviewPNGProbe.blankRaster(width: 1080, height: 1080)
        let narrow = try YearInReviewPNGProbe.blankRaster(width: 1079, height: 1920)
        for geometry in Geometry.allCases {
            for invalid in [Data(), square, narrow] {
                try await reject(invalid, as: geometry)
            }
            var excessive = try YearInReviewPNGProbe.blankPNG(geometry: geometry)
            // Preserve a structurally valid length and the final IEND. The header
            // and the chunk list alone cannot detect an exceeded byte budget.
            let extra = geometry.maxPNGBytes + 1 - excessive.count
            let length = UInt32(extra - 12).bigEndian
            var chunk = withUnsafeBytes(of: length) { Data($0) }
            chunk.append(contentsOf: "IDAT".utf8)
            chunk.append(Data(repeating: 0, count: extra - 8))
            excessive.insert(contentsOf: chunk, at: excessive.endIndex - 12)
            #expect(excessive.count == geometry.maxPNGBytes + 1)
            try await reject(excessive, as: geometry)
        }
    }

    private func reject(_ bytes: Data, as geometry: Geometry) async throws {
        do {
            _ = try YearInReviewCardPNG.fromLocalRaster(bytes, geometry: geometry)
            Issue.record("Die Rasterprüfung akzeptierte falsche Maße oder eine ungültige Datenmenge.")
        } catch let reason as YearInReviewPreviewError {
            #expect(reason == .unavailable)
        }
        do {
            _ = try await YearInReviewRasterWorker.shared.decode(bytes, geometry: geometry)
            Issue.record("Das Bild durfte nicht als Vorschau dekodiert werden.")
        } catch let reason as YearInReviewPreviewError {
            #expect(reason == .unavailable)
        }
        do {
            _ = try YearInReviewPNGProbe.decode(bytes, geometry: geometry)
            Issue.record("Die unabhängige Prüfung hat ein unzulässiges Bild akzeptiert.")
        } catch let reason as YearInReviewPNGProbe.Failure {
            #expect(reason == .format)
        }
    }
}
#endif
