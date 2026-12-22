#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct YearInReviewShareSessionTests {
    @Test func noActionUntilReadyAndOldControlCannotShareAReplacement() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let id = try model.openDefaultHistoryCard(.club)
        let probe = YearInReviewShareProbe()
        probe.tap(model, cardID: id)
        #expect(model.previewControls(cardID: id).sharing == nil)
        let drawing = YearInReviewPreviewProbe()
        defer { drawing.gate.release() }
        let job = try await drawing.holdFirst(in: model, cardID: id)
        probe.tap(model, cardID: id)
        #expect(model.previewControls(cardID: id).sharing == nil)
        #expect(probe.handoff.activeSessionID == nil)
        drawing.gate.release()
        await job.value
        let first = try #require(model.previewControls(cardID: id).sharing)
        model.configurePreview(.local)
        _ = try await model.generateTestPreview(cardID: id)
        first.session.start(first.ticket, anchor: probe.anchor(), handoff: probe.handoff, presenter: probe.presenter)
        #expect(probe.handoff.activeSessionID == nil && probe.factoryCount == 0)
    }

    @Test func twoTapsReserveOnceAndCompletionCannotReleaseOrFinishANewerSheet() async throws {
        let setup = try YearInReviewModelSetup()
        try await setup.withSharePreview { model, id, probe in
            let session = model.cardSession.preview.share
            probe.tap(model, cardID: id)
            let first = try #require(probe.handoff.activeSessionID)
            probe.tap(model, cardID: id)
            let sheet = try await probe.mounted()
            probe.tap(model, cardID: id)
            #expect(probe.factoryCount == 1 && session.busy)
            sheet.events.complete(.cancelled)
            sheet.events.complete(.failed)
            #expect(sheet.item.read() == nil)
            probe.handoff.cancelUnpresented(id: first)
            #expect(probe.handoff.activeSessionID == first)
            sheet.events.didDismiss()
            #expect(!session.busy && !session.failed && model.cardPreview.result != nil)
            probe.tap(model, cardID: id)
            let next = try await probe.mounted(1)
            let second = try #require(probe.handoff.activeSessionID)
            #expect(first != second)
            sheet.events.complete(.failed)
            sheet.events.didDismiss()
            #expect(probe.handoff.activeSessionID == second && session.busy && !session.failed)
            #expect(next.item.read() != nil)
            next.events.didDismiss()
            #expect(!session.busy && probe.handoff.activeSessionID == nil)
            #expect(next.item.read() == nil)
        }
    }

    @Test func lateFailureBelongsOnlyToTheLastUnreplacedAttempt() async throws {
        let setup = try YearInReviewModelSetup()
        try await setup.withSharePreview { model, id, probe in
            let session = model.cardSession.preview.share
            probe.tap(model, cardID: id)
            let first = try await probe.mounted()
            first.events.didDismiss()
            #expect(!session.busy && !session.failed && probe.handoff.activeSessionID == nil)
            first.events.complete(.failed)
            #expect(session.failed && probe.factoryCount == 1)
            probe.tap(model, cardID: id)
            let second = try await probe.mounted(1)
            second.events.didDismiss()
            probe.tap(model, cardID: id)
            let third = try await probe.mounted(2)
            second.events.complete(.failed)
            #expect(session.busy && !session.failed && third.dismissCount == 0)
            third.events.didDismiss()
            model.discardPreview(cardID: id)
            third.events.complete(.failed)
            #expect(!session.busy && !session.failed && probe.handoff.activeSessionID == nil)
        }
    }

    @Test func presentationRefusalAndActivityErrorRequireAnExplicitRetry() async throws {
        try await checkRetry(.card)
    }

    @Test func aFailedStoryAttemptLeavesItsUnchangedPreviewAvailableForAnExplicitRetry() async throws {
        try await checkRetry(.story)
    }

    private func checkRetry(_ geometry: YearInReviewCardGeometry) async throws {
        let setup = try YearInReviewModelSetup()
        try await setup.withSharePreview(geometry: geometry) { model, id, probe in
            let preview = try #require(model.cardPreview.result)
            let request = try #require(model.cardSession.preview.request)
            let session = model.cardSession.preview.share
            probe.attach = false
            probe.tap(model, cardID: id)
            try await dataSafetyEventually("Eine abgelehnte Anzeige muss freigeben.") { !session.busy }
            #expect(probe.handoff.activeSessionID == nil && probe.presentations.isEmpty)
            #expect(session.failed && probe.factoryCount == 1)
            probe.attach = true
            probe.tap(model, cardID: id)
            let first = try await probe.mounted()
            let old = try first.pngProvider()
            first.events.complete(.failed)
            first.events.complete(.finished)
            #expect(session.busy)
            #expect(first.item.read() == nil && probe.handoff.activeSessionID != nil)
            first.events.didDismiss()
            #expect(session.failed && !session.busy)
            #expect(probe.factoryCount == 2 && model.cardPreview.result === preview)
            probe.tap(model, cardID: id)
            let next = try await probe.mounted(1)
            #expect(!session.failed)
            let denied = await YearInReviewShareProbe.pullPNG(old)
            #expect(denied == nil && model.cardSession.preview.request == request)
            #expect(model.cardGeometry == geometry && probe.factoryCount == 3)
            let same = next.item.read() == preview.png
            #expect(same)
            next.events.complete(.finished)
            #expect(session.busy && !session.failed)
            next.events.didDismiss()
            #expect(!session.busy && !session.failed)
        }
    }

    @Test func missingHiddenOccupiedAndForeignAnchorsNeverStartAPresentation() async throws {
        let setup = try YearInReviewModelSetup()
        try await setup.withSharePreview { model, id, probe in
            let action = try #require(model.previewControls(cardID: id).sharing)
            action.session.start(action.ticket, anchor: nil, handoff: probe.handoff, presenter: probe.presenter)
            #expect(action.session.failed && !action.session.busy)
            probe.visible = false
            probe.tap(model, cardID: id)
            probe.visible = true
            probe.occupied = true
            probe.tap(model, cardID: id)
            probe.occupied = false
            probe.foreground = false
            probe.tap(model, cardID: id)
            probe.foreground = true
            let foreign = YearInReviewShareProbe()
            action.session.start(action.ticket, anchor: foreign.anchor(),
                                 handoff: probe.handoff, presenter: probe.presenter)
            #expect(probe.handoff.activeSessionID == nil && probe.factoryCount == 0)
            probe.prepare = { [weak probe] in probe?.sourceID = UUID() }
            probe.tap(model, cardID: id)
            try await dataSafetyEventually("Ein anderer Host muss die Reservierung beenden.") {
                probe.handoff.activeSessionID == nil
            }
            #expect(probe.factoryCount == 1 && probe.presentations.isEmpty)
        }
    }

    @Test func inactiveDuringSystemTransitionRemainsValidButAnAnchorCannotReturnAfterDetach() async throws {
        let setup = try YearInReviewModelSetup()
        try await setup.withSharePreview { model, id, probe in
            let action = try #require(model.previewControls(cardID: id).sharing)
            let anchor = probe.anchor()
            action.session.start(action.ticket, anchor: anchor, handoff: probe.handoff, presenter: probe.presenter)
            let sheet = try await probe.mounted()
            probe.foreground = false
            let bytes = try #require(sheet.item.read())
            probe.foreground = true
            anchor.detach()
            anchor.detach()
            #expect(sheet.item.read() == nil)
            let alreadyGiven = bytes == model.cardPreview.result?.png
            #expect(alreadyGiven)
            try await dataSafetyEventually("Nur der eigene Dialog muss schließen.") { sheet.dismissCount == 1 }
            #expect(action.session.busy)
            sheet.events.didDismiss()
            action.session.start(action.ticket, anchor: anchor, handoff: probe.handoff, presenter: probe.presenter)
            #expect(!action.session.busy && probe.presentations.count == 1)

            probe.tap(model, cardID: id)
            let detached = try await probe.mounted(1)
            detached.isAttached = false
            let denied = detached.item.read() == nil
            #expect(denied && action.session.busy)
            detached.events.didDismiss()
            #expect(!action.session.busy && probe.handoff.activeSessionID == nil)
        }
    }
}
#endif
