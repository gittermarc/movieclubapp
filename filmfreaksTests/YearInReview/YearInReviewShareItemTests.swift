#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
import UniformTypeIdentifiers
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct YearInReviewShareItemTests {
    @Test func bothPerspectivesHaveOnePNGAndExactlyTheDisplayedBytesEvenOnDelayedRead() async throws {
        for perspective in [YearInReviewPerspective.club, .personal] {
            let setup = try YearInReviewModelSetup()
            try await setup.withSharePreview(perspective) { model, id, probe in
                let visible = try #require(model.cardPreview.result)
                let render = model.cardSession.preview.request
                probe.tap(model, cardID: id)
                let sheet = try await probe.mounted()
                let providers = sheet.item.providers(requireLive: false)
                try #require(providers.count == 1)
                let provider = try #require(providers.first)
                #expect(provider.suggestedName == "Filmjahr-2026.png")
                #expect(provider.registeredTypeIdentifiers == ["public.png"])
                #expect(!provider.hasItemConformingToTypeIdentifier(UTType.jpeg.identifier))
                #expect(!provider.hasItemConformingToTypeIdentifier(UTType.text.identifier))
                #expect(!provider.hasItemConformingToTypeIdentifier(UTType.url.identifier))
                let bytes = await read(provider)
                let identical = bytes == visible.png
                #expect(identical)
                #expect(model.cardPreview.result === visible)
                #expect(model.cardSession.preview.request == render)
                model.leaveCardTarget()
                let denied = await read(provider)
                let blocked = denied == nil
                let copyStillMatches = bytes == visible.png
                #expect(blocked && copyStillMatches)
                sheet.events.didDismiss()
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
            let rejected = await read(provider)
            #expect(rejected == nil)
            sheet.events.didDismiss()
        }
    }

    @Test func theIsolatedReceiverFinishesOnlyAfterAnExplicitRequest() async throws {
        let setup = try YearInReviewModelSetup()
        try await setup.withSharePreview(.personal) { model, id, probe in
            let action = try #require(model.previewControls(cardID: id).sharing)
            #expect(!action.session.locallyChecked && !action.session.busy)
            action.session.start(action.ticket, anchor: probe.anchor(), handoff: probe.handoff,
                                 presenter: .localReceiver)
            try await dataSafetyEventually("Der isolierte Empfänger muss das Ergebnis zurückgeben.") {
                action.session.locallyChecked
            }
            #expect(probe.handoff.activeSessionID == nil)
            #expect(!action.session.busy && !action.session.failed)
            model.discardPreview(cardID: id)
            #expect(!action.session.locallyChecked)
        }
    }

    private func read(_ provider: NSItemProvider) async -> Data? {
        await withCheckedContinuation { continuation in
            _ = provider.loadDataRepresentation(forTypeIdentifier: UTType.png.identifier) { data, _ in
                continuation.resume(returning: data)
            }
        }
    }
}
#endif
