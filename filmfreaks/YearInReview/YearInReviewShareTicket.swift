import CoreGraphics
import Foundation

/// A button belongs to one successful render. It never keeps a retired bitmap alive.
@MainActor
struct YearInReviewShareTicket {
    private weak var model: YearInReviewModel?
    private weak var image: YearInReviewPreview?
    private let generation: UUID
    private let card: UUID
    private let render: UUID
    private let control: UUID
    private let motif: UUID
    private let version: YearInReviewPreviewVersion
    private let contents: YearInReviewCardContent
    private let profile: UUID?
    let geometry: YearInReviewCardGeometry

    init?(model: YearInReviewModel, cardID: UUID) {
        let slot = model.cardSession.preview
        guard model.cardID == cardID, let editor = model.cardEditor,
              let result = slot.state.result, let request = slot.request, let motif = slot.motif,
              model.cardGeometry == result.geometry,
              model.cardSession.cover.revision == motif, !model.cardSession.cover.lost,
              result.hasCover == (model.cardSession.cover.grant != nil) else { return nil }
        self.model = model
        image = result
        geometry = result.geometry
        generation = model.generation
        card = cardID
        render = request
        control = slot.controlID
        self.motif = motif
        version = slot.version
        contents = editor.content
        profile = model.profile?.id
    }

    var year: Int { contents.year }

    /// The report gate also checks active group, both activations, repair,
    /// read errors, revision of both lists and the frozen local day.
    func current(in session: YearInReviewShareSession) -> YearInReviewPreview? {
        guard let model, let image, model.generation == generation else { return nil }
        let slot = model.cardSession.preview
        guard slot.share === session, slot.request == render, slot.controlID == control,
              slot.version == version, slot.state.result === image,
              model.cardGeometry == geometry, image.geometry == geometry,
              geometry.matches(image.image), image.png.count <= geometry.maxPNGBytes,
              model.contentForPreview(card) == contents, model.profile?.id == profile,
              slot.motif == motif, model.cardSession.cover.revision == motif, !model.cardSession.cover.lost,
              image.hasCover == (model.cardSession.cover.grant != nil),
              model.generation == generation, slot.state.result === image else { return nil }
        return image
    }
}
