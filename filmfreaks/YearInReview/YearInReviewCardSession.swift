import Combine
import Foundation

/// One ephemeral choice per opening. The permission to act is kept outside
/// the editor value and never becomes part of the projected content.
@MainActor
final class YearInReviewCardSession {
    fileprivate struct Draft {
        let id = UUID()
        let generation: UUID
        var editor: YearInReviewCardEditor
    }

    fileprivate var draft: Draft?
    var hasDraft: Bool { draft != nil }
    let preview = YearInReviewPreviewSession()

    /// Also used while reading a failed gate. Clear synchronously without
    /// publishing a second view update during the current render.
    func discard() {
        preview.reset()
        draft = nil
    }
}

extension YearInReviewModel {
    var canOpenCard: Bool {
        guard !storyHidden, let snapshot, cardSession.draft == nil else { return false }
        switch perspective {
        case .club: return snapshot.report.totals.filmCount > 0
        case .personal: return (personal?.report.filmCount ?? 0) > 0
        }
    }

    private var currentCard: YearInReviewCardSession.Draft? {
        guard let draft = cardSession.draft else { return nil }
        guard generation == draft.generation, let snapshot, snapshot.report.year == draft.editor.year,
              perspective == draft.editor.perspective, perspective == .club || personal != nil else {
            cardSession.discard()
            return nil
        }
        return draft
    }

    var cardEditor: YearInReviewCardEditor? { currentCard?.editor }
    var cardID: UUID? { currentCard?.id }

    func openCard(generation token: UUID) {
        guard token == generation, canOpenCard, let snapshot else { return }
        let mine = personal
        guard perspective == .club || mine != nil,
              let editor = YearInReviewCardProjector.editor(club: snapshot, personal: mine),
              editor.perspective == perspective else { return }
        invalidateImages()
        objectWillChange.send()
        cardSession.draft = .init(generation: token, editor: editor)
    }

    func setCardOption(_ option: YearInReviewCardOption, enabled: Bool, cardID: UUID) {
        guard var draft = cardForAction(cardID),
              draft.editor.isAvailable(option), draft.editor.isSelected(option) != enabled,
              !enabled || !draft.editor.isAtLimit else { return }
        draft.editor.set(option, enabled: enabled)
        objectWillChange.send()
        cardSession.preview.reset()
        cardSession.draft = draft
    }

    func closeCard(cardID: UUID) {
        guard cardForAction(cardID) != nil else { return }
        leaveCardTarget()
    }

    func contentForPreview(_ id: UUID) -> YearInReviewCardContent? {
        cardForAction(id)?.editor.content
    }

    private func cardForAction(_ id: UUID) -> YearInReviewCardSession.Draft? {
        guard cardSession.draft?.id == id else { return nil }
        guard let draft = currentCard else {
            // Some read failures are not published. An action discovering one
            // must also retire the visible controls on the next render.
            leaveCardTarget()
            return nil
        }
        return draft
    }
}
