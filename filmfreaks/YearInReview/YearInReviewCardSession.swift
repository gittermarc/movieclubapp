import Combine
import Foundation

/// One ephemeral choice per opening. The permission to act is kept outside
/// the editor value and never becomes part of the projected content.
@MainActor
final class YearInReviewCardSession {
    fileprivate struct Draft {
        let id = UUID()
        let generation: UUID
        let winnerID: UUID?
        var editor: YearInReviewCardEditor
        var geometry = YearInReviewCardGeometry.card
    }

    fileprivate var draft: Draft?
    var hasDraft: Bool { draft != nil }
    let preview = YearInReviewPreviewSession()
    let cover = YearInReviewCoverSelection()

    func resetPreview() {
        preview.reset()
        if cover.lost { preview.state = .failed(.coverUnavailable) }
    }

    /// Also used while reading a failed gate. Clear synchronously without
    /// publishing a second view update during the current render.
    func discard() {
        cover.clear()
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
        let cover = cardSession.cover
        if let grant = cover.grant, !cover.lost,
           !draft.editor.isSelected(.title) || coverPolicy.grant(for: draft.winnerID) !== grant {
            cover.retire(in: cardSession.preview)
        }
        return draft
    }

    var cardEditor: YearInReviewCardEditor? { currentCard?.editor }
    var cardID: UUID? { currentCard?.id }
    var cardGeometry: YearInReviewCardGeometry? { currentCard?.geometry }

    func openCard(generation token: UUID) {
        guard token == generation, canOpenCard, let snapshot else { return }
        let mine = personal
        guard perspective == .club || mine != nil,
              let choice = YearInReviewCardProjector.selection(club: snapshot, personal: mine),
              choice.editor.perspective == perspective else { return }
        invalidateImages()
        objectWillChange.send()
        cardSession.draft = .init(generation: token, winnerID: choice.winnerID, editor: choice.editor)
    }

    func setCardGeometry(_ geometry: YearInReviewCardGeometry, cardID: UUID) {
        guard var draft = cardForAction(cardID), draft.geometry != geometry else { return }
        objectWillChange.send()
        cardSession.resetPreview()
        draft.geometry = geometry
        cardSession.draft = draft
    }

    func setCardOption(_ option: YearInReviewCardOption, enabled: Bool, cardID: UUID) {
        guard var draft = cardForAction(cardID),
              draft.editor.isAvailable(option), draft.editor.isSelected(option) != enabled,
              !enabled || !draft.editor.isAtLimit else { return }
        draft.editor.set(option, enabled: enabled)
        objectWillChange.send()
        if option == .title { cardSession.cover.clear() }
        cardSession.resetPreview()
        cardSession.draft = draft
    }

    func coverControl(cardID: UUID) -> YearInReviewCoverControl? {
        guard let draft = currentCard, draft.id == cardID, draft.editor.isSelected(.title) else { return nil }
        let choice = cardSession.cover
        let offered = coverPolicy.grant(for: draft.winnerID)
        let control = cardSession.preview.controlID
        let selected = choice.grant != nil
        return YearInReviewCoverControl(selected: selected, available: !choice.lost && offered != nil) {
            [weak self, weak offered] enabled in
            guard let self, enabled != selected, self.cardSession.preview.controlID == control,
                  let active = self.cardForAction(cardID), active.editor.isSelected(.title),
                  self.cardSession.preview.controlID == control else { return }
            if enabled {
                guard let offered, self.coverPolicy.grant(for: active.winnerID) === offered else { return }
            }
            self.objectWillChange.send()
            self.cardSession.preview.reset()
            self.cardSession.cover.choose(enabled ? offered : nil) { [weak self, weak offered] in
                guard let self, let offered, self.cardSession.cover.grant === offered else { return }
                self.objectWillChange.send()
                self.cardSession.cover.retire(in: self.cardSession.preview)
            }
        }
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
