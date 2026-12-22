#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
import UniformTypeIdentifiers
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct YearInReviewShareItemTests {
    @Test func bothPerspectivesHaveOnePNGAndExactlyTheDisplayedBytesEvenOnDelayedRead() async throws {
        try await verifyProvider(.card)
    }

    @Test func bothPerspectivesOfferExactlyTheFullStoryInsteadOfTheDefaultTicket() async throws {
        try await verifyProvider(.story)
    }

    private func verifyProvider(_ geometry: YearInReviewCardGeometry) async throws {
        for perspective in [YearInReviewPerspective.club, .personal] {
            let setup = try YearInReviewModelSetup()
            try await setup.withSharePreview(perspective, geometry: geometry) { model, id, probe in
                let visible = try #require(model.cardPreview.result)
                let render = model.cardSession.preview.request
                probe.tap(model, cardID: id)
                let sheet = try await probe.mounted()
                defer { sheet.events.didDismiss() }
                let provider = try sheet.pngProvider()
                #expect(provider.suggestedName == "Filmjahr-2026.png")
                #expect(!provider.hasItemConformingToTypeIdentifier(UTType.jpeg.identifier))
                #expect(!provider.hasItemConformingToTypeIdentifier(UTType.text.identifier))
                #expect(!provider.hasItemConformingToTypeIdentifier(UTType.url.identifier))
                let bytes = await YearInReviewShareProbe.pullPNG(provider)
                let identical = bytes == visible.png
                #expect(identical)
                let png = try #require(bytes)
                let decoded = try YearInReviewPNGProbe.decode(png, geometry: geometry)
                #expect(decoded.width == 1080 && decoded.height == (geometry == .card ? 1350 : 1920))
                #expect(model.cardPreview.result === visible)
                #expect(model.cardSession.preview.request == render)
                model.leaveCardTarget()
                let denied = await YearInReviewShareProbe.pullPNG(provider)
                let blocked = denied == nil
                let copyStillMatches = bytes == visible.png
                #expect(blocked && copyStillMatches)
            }
        }
    }

    @Test func theSystemFactoryAndLiveDataLoaderStayClosedInTheHostedProcess() async throws {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        #expect(YearInReviewSharePresenter.liveIfPermitted == nil)
        let setup = try YearInReviewModelSetup()
        try await setup.withSharePreview { model, id, probe in
            let action = try #require(model.previewControls(cardID: id).sharing)
            let protected = YearInReviewSharePresenter.guardedSystem(probe.presenter.make)
            action.session.start(action.ticket, anchor: probe.anchor(), handoff: probe.handoff, presenter: protected)
            try await dataSafetyEventually("Die gesperrte Factory muss die Reservierung freigeben.") {
                probe.handoff.activeSessionID == nil
            }
            #expect(probe.factoryCount == 0 && probe.presentations.isEmpty)
            #expect(action.session.failed)
            probe.tap(model, cardID: id)
            let sheet = try await probe.mounted()
            let provider = try #require(sheet.item.providers(requireLive: true).first)
            let rejected = await YearInReviewShareProbe.pullPNG(provider)
            #expect(rejected == nil)
            sheet.events.didDismiss()
        }
    }

    @Test func theIsolatedReceiverFinishesOnlyAfterAnExplicitRequest() async throws {
        try await verifyReceiver(.card)
    }

    @Test func theIsolatedReceiverFinishesOnlyAfterAnExplicitStoryRequest() async throws {
        try await verifyReceiver(.story)
    }

    private func verifyReceiver(_ geometry: YearInReviewCardGeometry) async throws {
        let setup = try YearInReviewModelSetup()
        try await setup.withSharePreview(.personal, geometry: geometry) { model, id, probe in
            let action = try #require(model.previewControls(cardID: id).sharing)
            let preview = try #require(model.cardPreview.result)
            let render = try #require(model.cardSession.preview.request)
            #expect(!action.session.locallyChecked && !action.session.busy)
            action.session.start(action.ticket, anchor: probe.anchor(), handoff: probe.handoff,
                                 presenter: .localReceiver)
            let reservation = try #require(probe.handoff.activeSessionID)
            probe.tap(model, cardID: id)
            #expect(probe.handoff.activeSessionID == reservation)
            try await dataSafetyEventually("Der isolierte Empfänger muss das Ergebnis zurückgeben.") {
                action.session.locallyChecked
            }
            #expect(probe.handoff.activeSessionID == nil)
            #expect(!action.session.busy && !action.session.failed)
            #expect(probe.factoryCount == 0 && model.cardSession.preview.request == render)
            #expect(action.ticket.current(in: action.session) === preview)
            model.discardPreview(cardID: id)
            #expect(!action.session.locallyChecked)
            #expect(model.cardGeometry == geometry)
        }
    }
}
#endif
