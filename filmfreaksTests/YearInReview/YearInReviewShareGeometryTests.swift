#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct YearInReviewShareGeometryTests {
    @Test(arguments: [YearInReviewCardGeometry.card, .story])
    func aGeometryRoundTripCannotReviveAnApprovedCoverOrItsProvider(geometry: YearInReviewCardGeometry) async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let source = YearInReviewCoverProbe()
        let model = try await source.open(setup)
        defer { model.close() }
        let id = try source.select(in: model)
        model.setCardGeometry(geometry, cardID: id)
        let content = try #require(model.cardEditor?.content)
        let original = try await model.generateTestPreview(cardID: id)
        let request = try #require(model.cardSession.preview.request)
        let controls = model.previewControls(cardID: id)
        let old = try #require(controls.sharing)
        #expect(original.hasCover && original.geometry == geometry && old.ticket.geometry == geometry)
        let probe = YearInReviewShareProbe()
        probe.tap(model, cardID: id)
        let first = try await probe.mounted()
        defer { first.events.didDismiss() }
        let provider = try first.pngProvider()
        let lease = try #require(probe.handoff.activeSessionID)

        model.setCardGeometry(geometry == .card ? .story : .card, cardID: id)
        model.expectIdlePreview()
        #expect(model.cardSession.preview.request == nil && old.ticket.current(in: old.session) == nil)
        #expect(first.item.read() == nil)
        model.setCardGeometry(geometry, cardID: id)
        controls.generate()
        model.expectIdlePreview()
        #expect(model.cardEditor?.content == content && model.coverControl(cardID: id)?.selected == true)
        #expect(source.reads.count == 1 && source.remote == 0)
        try await dataSafetyEventually("Der Formatwechsel muss die alte Übergabe schließen.") {
            first.dismissCount == 1
        }
        #expect(old.session.busy && probe.handoff.activeSessionID == lease)
        first.events.didDismiss()
        #expect(probe.handoff.activeSessionID == nil)

        let current = try await model.generateTestPreview(cardID: id)
        #expect(current !== original && current.hasCover && current.text == original.text)
        #expect(current.geometry == geometry && model.cardSession.preview.request != request)
        controls.discard()
        old.session.start(old.ticket, anchor: probe.anchor(), handoff: probe.handoff, presenter: probe.presenter)
        #expect(probe.handoff.activeSessionID == nil && old.ticket.current(in: old.session) == nil)
        #expect(model.cardPreview.result === current)
        probe.tap(model, cardID: id)
        probe.tap(model, cardID: id)
        let second = try await probe.mounted(1)
        defer { second.events.didDismiss() }
        first.events.complete(.failed)
        first.events.didDismiss()
        let denied = await YearInReviewShareProbe.pullPNG(provider)
        let fresh = try second.pngProvider()
        let payload = await YearInReviewShareProbe.pullPNG(fresh)
        let identical = payload == current.png
        #expect(denied == nil && identical && probe.factoryCount == 2)
        let png = try #require(payload)
        let decoded = try YearInReviewPNGProbe.decode(png, geometry: geometry)
        #expect(decoded.width == 1080 && decoded.height == (geometry == .card ? 1350 : 1920))
        #expect(!old.session.failed && old.session.busy && source.reads.count == 2 && source.remote == 0)
        second.events.complete(.cancelled)
        #expect(old.session.busy && second.item.read() == nil)
        second.events.didDismiss()
        #expect(!old.session.busy && !old.session.failed && model.cardPreview.result === current)
    }

    @Test func aFormatChangeInsideTheFactoryStopsPresentationEvenAfterReturningToTheStory() async throws {
        let setup = try YearInReviewModelSetup()
        try await setup.withSharePreview(geometry: .story) { model, id, probe in
            let old = try #require(model.previewControls(cardID: id).sharing)
            probe.prepare = {
                model.setCardGeometry(.card, cardID: id)
                model.setCardGeometry(.story, cardID: id)
            }
            probe.tap(model, cardID: id)
            try #require(probe.handoff.activeSessionID != nil)
            try await dataSafetyEventually("Die unmontierte Freigabe muss zurückgenommen werden.") {
                probe.handoff.activeSessionID == nil
            }
            #expect(probe.factoryCount == 1 && probe.presentations.isEmpty)
            #expect(model.cardGeometry == .story && old.ticket.current(in: old.session) == nil)
            #expect(!old.session.busy && !old.session.failed)
            model.expectIdlePreview()
        }
    }
}
#endif
