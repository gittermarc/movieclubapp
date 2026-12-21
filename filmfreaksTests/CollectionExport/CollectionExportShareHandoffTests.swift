#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct CollectionExportShareHandoffTests {
    @Test func aPushBeforeMountReleasesTheReservationWithoutWaitingForASheet() async throws {
        try await CollectionExportShareRig.check { rig in
            let inbox = AppPushInbox()
            let window = UUID()
            inbox.handoffs.register(windowID: window, coordinator: rig.handoff)
            defer { inbox.handoffs.unregister(windowID: window) }

            rig.tap()
            try #require(rig.handoff.activeSessionID != nil)
            let opened = try beginPush(inbox, in: window)
            try await opened.wait()
            #expect(opened.value == 1 && inbox.pendingCount == 0)
            #expect(rig.factories == 0 && rig.sheets.isEmpty)
            #expect(rig.handoff.activeSessionID == nil && !rig.opening.isConfirmed)
            #expect(!rig.handoff.isTransitioning && !rig.handoff.hasPendingRequest)
        }
    }

    @Test func aConcurrentEditorKeepsItsFailedCheckpointAndDoesNotStartAnExportOnRetry() async throws {
        try await CollectionExportShareRig.check { rig in
            let disk = RatingDraftTestFileAccess()
            let closes = TestEventCounter()
            let flow = try await edit(rig.stores, disk: disk, handoff: rig.handoff, closes: closes)
            disk.failWrites = true
            flow.editor.editComment("Nur Entwurf")
            rig.tap()
            #expect(rig.handoff.activeSessionID == flow.request.id)
            #expect(!rig.handoff.hasPendingRequest && !rig.opening.isConfirmed)

            let opened = TestEventCounter()
            rig.handoff.request { opened.increment() }
            try await dataSafetyEventually("Die Entwurfssicherung muss erneut angefordert werden.") {
                rig.handoff.checkpointFailed
            }
            rig.tap()
            #expect(rig.handoff.hasPendingRequest && rig.handoff.checkpointFailed)
            #expect(flow.editor.canEdit && rig.factories == 0 && closes.value == 0)
            disk.failWrites = false
            rig.handoff.retry()
            try await closes.wait()
            #expect(opened.value == 0)
            flow.didDisappear()
            rig.handoff.didDismiss(id: flow.request.id)
            #expect(opened.value == 1 && rig.handoff.activeSessionID == nil)
            #expect(rig.factories == 0 && rig.sheets.isEmpty)
        }
    }

    @Test func crossWindowPushWaitsForBothTheFinalDraftAndActualActivityRemoval() async throws {
        try await CollectionExportShareRig.check { rig in
            let inbox = AppPushInbox()
            let editor = AppRatingHandoffCoordinator()
            let local = UUID(), remote = UUID()
            inbox.handoffs.register(windowID: local, coordinator: rig.handoff)
            inbox.handoffs.register(windowID: remote, coordinator: editor)
            defer {
                inbox.handoffs.unregister(windowID: local)
                inbox.handoffs.unregister(windowID: remote)
            }
            let disk = RatingDraftTestFileAccess()
            let closes = TestEventCounter()
            let flow = try await edit(rig.stores, disk: disk, handoff: editor, closes: closes)
            let key = try #require(flow.editor.context?.key)
            disk.failWrites = true
            flow.editor.editComment("Privat")
            rig.tap()
            let sheet = try await rig.mounted()
            let id = try #require(rig.handoff.activeSessionID)
            let provider = try sheet.provider()
            let type = sheet.item.typeIdentifier
            let queued = CollectionExportShareRead(provider, type: type)
            let opened = try beginPush(inbox, in: local)
            try await queued.expect(nil)
            try await dataSafetyEventually("Beide Fenster müssen den Push zurückhalten.") {
                editor.checkpointFailed && sheet.dismissals == 1
            }
            sheet.events.complete(.cancelled)
            rig.handoff.cancelUnpresented(id: id)
            #expect(rig.handoff.activeSessionID == id)
            #expect(opened.value == 0 && editor.hasPendingRequest && closes.value == 0)
            #expect(inbox.claim(windowID: remote, isReady: true) == nil)

            flow.editor.editComment("Letzte lokale Eingabe")
            disk.failWrites = false
            editor.retry()
            try await closes.wait()
            let freshDrafts = makeDrafts(rig.stores, disk: disk)
            let draft = try await freshDrafts.load(key: key)
            #expect(draft?.content.comment == "Letzte lokale Eingabe")
            #expect(draft?.revision == flow.editor.draftRevision)
            #expect(rig.stores.movies.pendingRatingChangesCount == 0)
            flow.didDisappear()
            editor.didDismiss(id: flow.request.id)
            #expect(opened.value == 0 && inbox.pendingCount == 1)
            #expect(rig.handoff.activeSessionID == id)
            sheet.remove()
            try await opened.wait()
            sheet.events.didDismiss()
            #expect(opened.value == 1 && inbox.pendingCount == 0)
            #expect(rig.handoff.activeSessionID == nil && editor.activeSessionID == nil)
            try await CollectionExportShareRead(provider, type: type).expect(nil)
        }
    }

    private func beginPush(_ inbox: AppPushInbox, in window: UUID) throws -> TestEventCounter {
        let request = try #require(inbox.enqueue(groupID: "review-other"))
        let claimed = inbox.claim(windowID: window, isReady: true)
        try #require(claimed == request)
        let opened = TestEventCounter()
        let accepted = inbox.handoffForPush(request: request, windowID: window, then: {
            opened.increment()
            inbox.complete(requestID: request.id, windowID: window)
        }, onCancel: { Issue.record("Ein angenommener Push wurde unerwartet verworfen.") })
        try #require(accepted)
        return opened
    }

    private func makeDrafts(_ stores: CollectionExportTestStores, disk: RatingDraftTestFileAccess) -> RatingDraftStore {
        let clock = RatingCoordinatorTestClock()
        clock.now = YearInReviewHistory.now
        return RatingDraftStore(rootURL: stores.resources.rootURL, fileAccess: disk, timing: clock, debounce: 600)
    }

    private func edit(_ stores: CollectionExportTestStores, disk: RatingDraftTestFileAccess,
                      handoff: AppRatingHandoffCoordinator, closes: TestEventCounter) async throws
        -> MovieRatingFlowSession {
        let request = MovieRatingFlowRequest(movieId: YearInReviewHistory.id(15),
            writeContext: stores.movies.ratingWriteContext, entry: .ownRating)
        let flow = MovieRatingFlowSession(request: request, draftStore: makeDrafts(stores, disk: disk))
        await flow.activate(movieStore: stores.movies, userStore: stores.users)
        try #require(flow.editor.canEdit)
        let registered = handoff.register(id: request.id, close: { await flow.checkpointForNavigation() },
                                          dismiss: { closes.increment() })
        try #require(registered)
        return flow
    }
}
#endif
