import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingContinuationContextTests {
    @Test(arguments: [false, true])
    func profileAndGroupRoundTripsRetireTheOriginalSaveEvenBeforeAnyViewCallback(groupRoundTrip: Bool) async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let session = await f.makeSession()
        f.register(session)
        session.editor.editComment("Ursprüngliches Profil")
        f.draftFiles.pauseNextRemove = true
        let saving = Task { await f.advance(session) }
        try await f.draftFiles.operationGate.whileHeld(operation: saving) {
            if groupRoundTrip {
                f.movies.activateGroup(id: "other", name: "Andere Gruppe", refresh: false)
                f.users.activate(context: f.movies.ratingWriteContext)
                f.users.selectedUser = f.member
                f.movies.activateGroup(id: nil, name: nil, refresh: false)
                f.users.activate(context: f.movies.ratingWriteContext)
                f.users.selectedUser = f.member
            } else {
                f.users.selectedUser = f.namesake
                f.users.selectedUser = f.member
            }
            #expect(f.model.run == nil)
            #expect(f.model.operationID == nil)
        }
        #expect(f.nextRequests.isEmpty)
        #expect(f.dismissals.isEmpty)
        #expect(session.feedbackText == nil)
        #expect(f.journal.writes.count == 1)
        #expect(f.journal.writes[0].mutation.key.reviewerId == f.member.id)
    }

    @Test func localAndNamedDefaultNeverShareContinuationRightsAndUserGroupRoundTripAlsoRetires() throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let id = try #require(f.model.start(context: f.context))
        let original = try #require(f.model.run)
        f.users.currentGroupId = "default"
        #expect(!f.model.isCurrent(original))
        f.users.currentGroupId = nil
        #expect(!f.model.isCurrent(original))
        #expect(f.model.takeNextRequest(runID: id) == nil)
        f.model.cancel()
        f.movies.activateGroup(id: "default", name: "Lokale benannte Gruppe", refresh: false)
        #expect(f.model.start(context: original.context) == nil)
        #expect(f.model.run == nil)
    }

    @Test func aNewShellCommandRetiresTheRunSynchronouslyBeforeSwiftUIConsumesIt() async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let session = await f.makeSession()
        f.register(session)
        session.editor.editComment("Noch offener Auftrag")
        f.draftFiles.pauseNextRemove = true
        let saving = Task { await f.advance(session) }
        try await f.draftFiles.operationGate.whileHeld(operation: saving) {
            f.navigation.request(.settings)
            #expect(f.model.run == nil)
            #expect(f.navigation.pendingIntent != nil)
        }
        #expect(f.nextRequests.isEmpty)
        #expect(f.dismissals.isEmpty)
        #expect(f.model.completionMessage == nil)
    }

    @Test func globalPushDuringSaveOwnsTheHandoffAndCannotOpenASecondContinuationTarget() async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let inbox = AppPushInbox()
        let window = UUID()
        inbox.handoffs.register(windowID: window, coordinator: f.handoff)
        defer { inbox.handoffs.unregister(windowID: window) }
        let session = await f.makeSession()
        f.register(session)
        session.editor.editComment("Vor Mitteilung speichern")
        f.draftFiles.pauseNextRemove = true
        var pushes = 0
        let saving = Task { await f.advance(session) }
        try await f.draftFiles.operationGate.whileHeld(operation: saving) {
            let push = try #require(inbox.enqueue(groupID: "other"))
            #expect(inbox.claim(windowID: window, isReady: true) == push)
            #expect(inbox.handoffForPush(request: push, windowID: window, then: { pushes += 1 }, onCancel: {}))
            #expect(f.model.run == nil)
            #expect(pushes == 0)
        }
        try await dataSafetyEventually("Push must secure the existing editor") { f.dismissals.count == 1 }
        #expect(pushes == 0)
        #expect(f.nextRequests.isEmpty)
        f.didDismiss(session)
        #expect(pushes == 1)
        #expect(f.nextRequests.isEmpty)
        #expect(f.model.run == nil)
        #expect(f.journal.writes.count == 1)
        f.didDismiss(session)
        #expect(pushes == 1)
    }

    @Test func aNewGlobalRequestAfterSaveSupersedesAnAlreadyQueuedContinuation() async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let session = await f.makeSession()
        f.register(session)
        session.editor.editComment("Lokal angenommen")
        await f.advance(session)
        try await dataSafetyEventually("Continuation must wait for actual dismissal") { f.dismissals.count == 1 }
        #expect(f.nextRequests.isEmpty)
        var global = 0
        f.handoff.request { global += 1 }
        #expect(f.model.run == nil)
        f.didDismiss(session)
        #expect(global == 1)
        #expect(f.nextRequests.isEmpty)
    }

    @Test func missingOriginalRunAdmissionCannotLoadAnEmptyReplacementEditor() async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let id = try #require(f.model.start(context: f.context))
        let request = try #require(f.model.takeNextRequest(runID: id))
        f.model.cancel()
        let session = await f.makeSession(request)
        #expect(session.resumeUnavailableMessage != nil)
        #expect(!session.editor.canEdit)
        #expect(!session.editor.hasDraft)
        #expect(session.movie(in: f.movies) == nil)
        #expect(f.journal.writes.isEmpty)
    }
}
