import Foundation

/// Stays with the opening. Neither the renderer nor the PNG receives these
/// identities. Each asynchronous boundary checks the same immutable order.
@MainActor
struct YearInReviewPreviewOrder {
    let request = UUID()
    let card: UUID
    let content: YearInReviewCardContent
    let version: YearInReviewPreviewVersion
    let geometry: YearInReviewCardGeometry
    let control: UUID
    let motif: UUID

    func accepts(_ model: YearInReviewModel?) -> Bool {
        guard let model else { return false }
        let session = model.cardSession
        let slot = session.preview
        return !Task.isCancelled && slot.request == request && slot.controlID == control
            && model.contentForPreview(card) == content && slot.version == version
            && model.cardGeometry == geometry
            && !session.cover.lost && session.cover.revision == motif && slot.motif == motif
            && slot.request == request && slot.controlID == control
    }

    func read(for model: YearInReviewModel) -> YearInReviewCoverRead? {
        guard let grant = model.cardSession.cover.grant else { return nil }
        return YearInReviewCoverRead(grant: grant, year: content.year, perspective: content.perspective,
                                     member: model.personal?.report.memberID) { [weak model] in
            self.accepts(model)
        }
    }
}
