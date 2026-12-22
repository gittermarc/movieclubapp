#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension YearInReviewJourney {
    func checkCard(_ model: YearInReviewModel, before: YearInReviewJourneyState) async throws {
        model.openCard(generation: model.generation)
        let id = try #require(model.cardID)
        let editor = try #require(model.cardEditor)
        #expect(model.cardGeometry == .card)
        #expect(!editor.isAvailable(.average) && !editor.isAvailable(.title))
        #expect(editor.isSelected(.month))
        model.setCardOption(.month, enabled: false, cardID: id)
        model.setCardOption(.genre, enabled: false, cardID: id)
        try before.verify("Kartenauswahl")

        let expected: String
        switch model.perspective {
        case .personal:
            expected = "The Movie Club\nMein Jahr 2026\nFilme mit meinem Beitrag · 1"
        case .club:
            let date = editor.year == 2026 ? "2026\nStand 31. Dezember 2026" : "2027\nStand 2. Januar 2027"
            expected = "The Movie Club\nUnser Jahr \(date)\nFilme im Club · 1"
        }
        let content = try #require(model.cardEditor?.content)
        let initial = try await deliver(model, id: id, geometry: .card, expected: expected, before: before)
        model.previewControls(cardID: id).discard()
        model.setCardGeometry(.story, cardID: id)
        model.expectIdlePreview()
        #expect(model.cardEditor?.content == content && model.cardGeometry == .story)
        #expect(model.previewControls(cardID: id).sharing == nil)
        try before.verify("Formatwechsel")
        let second = try await deliver(model, id: id, geometry: .story, expected: expected, before: before)
        #expect(second != initial)
        model.closeCard(cardID: id)
        #expect(model.cardID == nil && model.cardPreview.result == nil)
    }

    private func deliver(_ model: YearInReviewModel, id: UUID, geometry: YearInReviewCardGeometry,
                         expected: String, before: YearInReviewJourneyState) async throws -> UUID {
        let preview = try await model.generateTestPreview(cardID: id)
        let render = try #require(model.cardSession.preview.request)
        #expect(preview.geometry == geometry)
        #expect(preview.image.width == 1080 && preview.image.height == (geometry == .card ? 1350 : 1920))
        #expect(preview.text == expected)
        try before.verify("PNG-Vorschau")

        // PR08's isolated receiver reads the PNG through the actual provider.
        let probe = YearInReviewShareProbe()
        let action = try #require(model.previewControls(cardID: id).sharing)
        #expect(action.ticket.geometry == geometry && !action.session.locallyChecked)
        action.session.start(action.ticket, anchor: probe.anchor(),
                             handoff: probe.handoff, presenter: .localReceiver)
        try await dataSafetyEventually("Die lokale Kartenprüfung muss beendet werden.") {
            action.session.locallyChecked
        }
        #expect(probe.handoff.activeSessionID == nil)
        #expect(!action.session.busy && !action.session.failed)
        #expect(model.cardPreview.result === preview)
        #expect(action.ticket.current(in: action.session) === preview)
        #expect(model.cardSession.preview.request == render)
        try before.verify("Lokaler Empfänger")
        return render
    }
}
#endif
