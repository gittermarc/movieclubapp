#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewPreviewLifecycleTests {
    @Test func aDoubleTapProducesOneRetainedImageWithTheRendererBytesAndExactReadback() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let token = try model.chooseHistoryCardExtras(.club)
        let editor = try #require(model.cardEditor)
        model.expectIdlePreview()
        let probe = YearInReviewPreviewProbe()
        defer { probe.gate.release() }
        let first = try await probe.holdFirst(in: model, cardID: token)
        model.requestPreview(cardID: token)
        #expect(model.previewTask == first)
        probe.gate.release()
        await first.value
        let retained = try #require(model.cardPreview.result)
        #expect(model.previewTask == nil)
        #expect(probe.inputs == [editor.content])
        #expect(probe.versions == [.current])
        #expect(!retained.png.isEmpty)
        #expect(retained.png == probe.lastPNG)
        let expected = [
            "The Movie Club", "Unser Jahr 2026", "Stand 30. September 2026", "Filme im Club · 5",
            "Stärkster Monat · März mit 3 Filmen", "Durchschnitt · 8,625 von 10 aus 8 Noten zu 3 Filmen",
            "Spitzenfilm · Flut"
        ].joined(separator: "\n")
        #expect(retained.text == expected)
        // A redundant tap on an already selected option changes no content.
        model.setCardOption(.title, enabled: true, cardID: token)
        model.requestPreview(cardID: token)
        let reread = try #require(model.cardPreview.result)
        #expect(reread === retained)
        #expect(reread.image === retained.image)
        #expect(model.previewTask == nil)
        #expect(probe.inputs.count == 1)
        #expect(setup.rig.fixture.loader.requestedGroups.isEmpty)
        #expect(setup.rig.fixture.cloud.sent.isEmpty)
    }

    @Test func undecodableBytesKeepTheSelectionUntilAnExplicitSuccessfulRetry() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = YearInReviewHistory.a
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        try await model.openPersonalYear()
        let token = try model.chooseHistoryCardExtras(.personal)
        let editor = try #require(model.cardEditor)
        let probe = YearInReviewPreviewProbe(.invalidPNG)
        defer { probe.gate.release() }
        let first = try await probe.holdFirst(in: model, cardID: token)
        probe.gate.release()
        await first.value
        guard case .failed(.unavailable) = model.cardPreview else {
            Issue.record("Eine PNG-Signatur allein ist kein lesbares Bild.")
            return
        }
        #expect(model.previewTask == nil)
        #expect(model.cardEditor == editor)
        #expect(probe.inputs == [editor.content])
        let preview = try await model.generateTestPreview(cardID: token)
        #expect(preview.text == YearInReviewCardText.plainText(for: editor.content))
        #expect(preview.png == probe.lastPNG)
        #expect(probe.inputs == [editor.content, editor.content])
    }

    @Test func titleFailureRequiresExplicitCorrectionAndClosingReleasesTheResult() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let token = try model.chooseHistoryCardExtras(.club)
        let editor = try #require(model.cardEditor)
        let probe = YearInReviewPreviewProbe(.tooLong)
        defer { probe.gate.release() }
        let first = try await probe.holdFirst(in: model, cardID: token)
        probe.gate.release()
        await first.value
        guard case .failed(.titleTooLong) = model.cardPreview else {
            Issue.record("Der Titel muss zur Korrektur angeboten werden.")
            return
        }
        #expect(model.cardEditor == editor)
        model.setCardOption(.title, enabled: false, cardID: token)
        model.expectIdlePreview()
        #expect(probe.inputs.count == 1)
        weak var held: YearInReviewPreview?
        do {
            let corrected = try await model.generateTestPreview(cardID: token)
            #expect(!corrected.text.contains("Flut"))
            #expect(corrected.text.contains("Durchschnitt · 8,625"))
            held = corrected
        }
        #expect(held != nil)
        model.closeCard(cardID: token)
        model.expectIdlePreview()
        #expect(held == nil)
        let fresh = try model.openDefaultHistoryCard(.club)
        model.requestPreview(cardID: token)
        model.expectIdlePreview()
        #expect(model.cardID == fresh)
        #expect(probe.inputs.count == 2)
    }
}
#endif
