#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension YearInReviewAcceptanceRun {
    func share(_ perspective: YearInReviewPerspective) async throws {
        let id = try #require(model.cardID)
        let personal = perspective == .personal
        let expected = [
            "The Movie Club", personal ? "Mein Jahr 2026" : "Unser Jahr 2026", "Stand 30. September 2026",
            personal ? "Filme mit meinem Beitrag · 4" : "Filme im Club · 5",
            "Stärkster Monat · März mit 3 Filmen", "Häufigstes Genre · Thriller bei 3 Filmen"
        ]
        let geometry: YearInReviewCardGeometry = personal ? .story : .card
        if personal { try await reviseTitle(id, lines: expected) }
        let lines = personal ? expected + ["Spitzenfilm · Flut"] : expected
        let text = lines.joined(separator: "\n")
        let editor = try #require(model.cardEditor)
        #expect(YearInReviewCardText.lines(for: editor.content) == lines)
        let visible = try await model.generateTestPreview(cardID: id)
        try #require(visible.geometry == geometry && visible.hasCover == personal)
        #expect(visible.text == text)
        let png = visible.png
        let decoded = try YearInReviewPNGProbe.decode(png, geometry: geometry)
        #expect(decoded.width == 1080 && decoded.height == (personal ? 1920 : 1350))
        try state.verify("Vorschau")

        let share = YearInReviewShareProbe()
        share.tap(model, cardID: id)
        share.tap(model, cardID: id)
        let sheet = try await share.mounted()
        #expect(share.factoryCount == 1)
        let provider = try sheet.pngProvider()
        let received = await YearInReviewShareProbe.pullPNG(provider)
        let matches = received == png
        #expect(matches && visible.text == text)
        try state.verify("Datenabruf")
        sheet.events.complete(personal ? .finished : .cancelled)
        sheet.events.didDismiss()
        #expect(share.handoff.activeSessionID == nil && sheet.item.read() == nil)
        let denied = await YearInReviewShareProbe.pullPNG(provider)
        let retired = denied == nil
        let retained = received == model.cardPreview.result?.png
        #expect(retired && retained && model.cardPreview.result === visible)
        #expect(model.cardPreview.result?.text == text)
        try state.verify("Übergabe beendet")

        model.closeCard(cardID: id)
        let returned = try #require(model.storyPage)
        try #require(returned.scene == .finale && returned.perspective == perspective)
        model.sendStory(.allNumbers, token: returned.token)
        #expect(model.storyPage == nil && model.story.numbersRequest != nil)
        #expect(model.cardEditor == nil && model.cardPreview.result == nil)
        try state.verify("Alle Zahlen")
    }

    /// The original permission is only for the synthetic Flut poster. A new
    /// title selection must not restore either its checkmark or the old ticket.
    private func reviseTitle(_ id: UUID, lines: [String]) async throws {
        model.setCardGeometry(.story, cardID: id)
        model.setCardOption(.title, enabled: true, cardID: id)
        let offer = try #require(model.coverControl(cardID: id))
        try #require(offer.available && !offer.selected)
        offer.set(true)
        let original = try await model.generateTestPreview(cardID: id)
        let expected = (lines + ["Spitzenfilm · Flut"]).joined(separator: "\n")
        #expect(original.hasCover && original.text == expected && original.geometry == .story)
        let controls = model.previewControls(cardID: id)
        let stale = try #require(controls.sharing)
        controls.discard()
        model.setCardOption(.title, enabled: false, cardID: id)
        #expect(stale.ticket.current(in: stale.session) == nil && model.coverControl(cardID: id) == nil)
        let bare = try #require(model.cardEditor)
        #expect(YearInReviewCardText.lines(for: bare.content) == lines)
        model.setCardOption(.title, enabled: true, cardID: id)
        offer.set(true)
        let fresh = try #require(model.coverControl(cardID: id))
        try #require(fresh.available && !fresh.selected)
        fresh.set(true)
        model.expectIdlePreview()
        #expect(model.cardGeometry == .story && model.coverControl(cardID: id)?.selected == true)
        try state.verify("Titel und Cover erneut gewählt")
    }
}
#endif
