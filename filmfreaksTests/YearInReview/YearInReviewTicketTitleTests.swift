#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
@testable import filmfreaks

@Suite(.serialized)
@MainActor
struct YearInReviewTicketTitleTests {
    @Test func unicodeAndWordBreaksKeepTheWinningTitleByteForByte() async throws {
        try await checkTitles(.card)
        try await checkTitles(.story)
    }

    private func checkTitles(_ geometry: YearInReviewCardGeometry) async throws {
        let titles = [
            "München-Pasing · Der letzte Überläufer",
            "A\u{0308}gypten 🎞️ 👩‍🚀 東京と映画館 · القاهرة",
            "星の王子さま und die Donaudampfschifffahrtsgesellschaftskapitänsmütze",
            "الحياة جميلة – מרחקים – Die Rückkehr",
            String(repeating: "Weltkino", count: 10)
        ]
        for title in titles {
            let editor = try selected(title)
            let layout = try YearInReviewTicketLayout.make(for: editor.content, geometry: geometry)
            let parts = layout.placements.filter { $0.role == .value(0) }
            try #require(!parts.isEmpty)
            let drawn = parts.map(\.type.source).joined()
            #expect(drawn.utf8.elementsEqual(title.utf8))
            let characters = parts.flatMap { Array($0.type.source) }
            #expect(characters == Array(title))
            let poster = try YearInReviewTicketLayout.make(for: editor.content, hasCover: true, geometry: geometry)
            let coverParts = poster.placements.filter { $0.role == .value(0) }
            #expect(coverParts.map(\.type.source).joined().utf8.elementsEqual(title.utf8))
            #expect(coverParts.flatMap { Array($0.type.source) } == Array(title))
            if title.hasPrefix("Weltkino") { #expect(parts.count >= 2) }
            let image = try await YearInReviewPreviewRenderer.local.preview(
                editor.content, version: .current, geometry: geometry
            )
            let decoded = try YearInReviewPNGProbe.decode(image.png, geometry: geometry)
            #expect(decoded.width == 1080 && decoded.height == (geometry == .card ? 1350 : 1920))
            #expect(image.text.hasSuffix("Spitzenfilm · \(title)"))
        }
    }

    @Test func unassignedGlyphAndBothWorkLimitsRejectTheEntireValue() throws {
        typealias Face = YearInReviewTicketType
        let missing = try Face.wrap("Kino\u{0378}", size: 32, limit: 12)
        let overlong = try Face.wrap("A" + String(repeating: "\u{0301}", count: 4096), size: 32, limit: 12)
        let overfull = try Face.wrap(String(repeating: "W", count: 60), size: 32, limit: 60, width: 84)
        #expect(missing == nil)
        #expect(overlong == nil)
        #expect(overfull == nil)
    }

    @Test func noFittingVariantNeverProducesAShortenedOrSilentlyReducedTicket() async throws {
        try await checkOverflow(.card)
        try await checkOverflow(.story)
    }

    private func checkOverflow(_ geometry: YearInReviewCardGeometry) async throws {
        for title in [String(repeating: "W", count: 720), String(repeating: "東", count: 5000)] {
            var editor = try selected(title)
            do {
                _ = try await YearInReviewPreviewRenderer.local.render(editor.content, .current, geometry: geometry)
                Issue.record("Der unpassende Titel darf keine Vorschau ergeben.")
            } catch let reason as YearInReviewPreviewError {
                #expect(reason == .titleTooLong)
            }
            #expect(editor.isSelected(.title))
            #expect(YearInReviewCardText.plainText(for: editor.content).hasSuffix(title))
            editor.set(.title, enabled: false)
            let image = try await YearInReviewPreviewRenderer.local.preview(
                editor.content, version: .current, geometry: geometry
            )
            #expect(!image.text.contains(title))
            #expect(!image.text.contains("Spitzenfilm"))
        }
    }

    private func selected(_ title: String) throws -> YearInReviewCardEditor {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        var films = YearInReviewHistory.watched
        let index = films.firstIndex { $0.id == YearInReviewHistory.id(13) }
        let winner = try #require(index)
        films[winner].title = title
        var editor = try YearInReviewCardFixture(films).clubEditor()
        editor.set(.month, enabled: false)
        editor.set(.genre, enabled: false)
        editor.set(.title, enabled: true)
        try #require(editor.isSelected(.title))
        return editor
    }
}
#endif
