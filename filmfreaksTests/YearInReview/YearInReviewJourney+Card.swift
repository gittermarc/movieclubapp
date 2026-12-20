#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension YearInReviewJourney {
    func checkCard(_ model: YearInReviewModel, before: YearInReviewJourneyState) async throws {
        model.openCard(generation: model.generation)
        let id = try #require(model.cardID)
        let editor = try #require(model.cardEditor)
        #expect(!editor.isAvailable(.average) && !editor.isAvailable(.title))
        #expect(editor.isSelected(.month))
        model.setCardOption(.month, enabled: false, cardID: id)
        model.setCardOption(.genre, enabled: false, cardID: id)
        try before.verify("Kartenauswahl")

        let preview = try await model.generateTestPreview(cardID: id)
        let expected: String
        switch model.perspective {
        case .personal:
            expected = "The Movie Club\nMein Jahr 2026\nFilme mit meinem Beitrag · 1"
        case .club:
            let date = editor.year == 2026 ? "2026\nStand 31. Dezember 2026" : "2027\nStand 2. Januar 2027"
            expected = "The Movie Club\nUnser Jahr \(date)\nFilme im Club · 1"
        }
        #expect(preview.text == expected)
        try before.verify("PNG-Vorschau")

        // PR08's isolated receiver reads the PNG through the actual provider.
        let probe = YearInReviewShareProbe()
        let action = try #require(model.previewControls(cardID: id).sharing)
        action.session.start(action.ticket, anchor: probe.anchor(),
                             handoff: probe.handoff, presenter: .localReceiver)
        try await dataSafetyEventually("Die lokale Kartenprüfung muss beendet werden.") {
            action.session.locallyChecked
        }
        #expect(probe.handoff.activeSessionID == nil)
        #expect(!action.session.busy && !action.session.failed)
        #expect(model.cardPreview.result === preview)
        try before.verify("Lokaler Empfänger")
        model.closeCard(cardID: id)
        #expect(model.cardID == nil && model.cardPreview.result == nil)
    }
}
#endif
