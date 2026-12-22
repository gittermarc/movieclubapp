import Foundation
import Testing
import UIKit
@testable import filmfreaks

@MainActor
struct MovieNightPollCloseProtectionTests {
    @Test func bulkDraftSurvivesSwipeAndCancelledTabChangeUntilUndo() async throws {
        try await withPlanningFixture { f in
            let command = try MovieNightPollCommand.createDatePoll(groupID: f.group, creatorID: f.member.id,
                title: "Unsere Runde", options: [.init(utcMinute: 30_000_060), .init(utcMinute: 30_000_120)],
                planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
            _ = await f.nights.performPoll(command, authority: f.planningAuthority(), now: PollTestSupport.now)
            let poll = try #require(f.nights.pollsByGroup[f.group]?.first)
            let model = MovieNightPollBallotModel(poll: poll, authority: f.planningAuthority(),
                makeAuthority: { f.planningAuthority() }, nights: f.nights, users: f.users, now: { PollTestSupport.now })
            model.acceptOpenDates()
            let draft = model.answers
            #expect(draft.count == 2 && model.isProtected)
            let presentation = UIPresentationController(presentedViewController: UIViewController(),
                                                        presenting: UIViewController())
            let controller = MovieNightDismissalGuard.Controller()
            var attempted = false
            controller.blocked = model.isProtected
            controller.onAttempt = { attempted = true }
            controller.install(on: presentation)
            defer { controller.restore() }
            #expect(!controller.presentationControllerShouldDismiss(presentation))
            controller.presentationControllerDidAttemptToDismiss(presentation)
            #expect(attempted && model.answers == draft)

            let handoff = AppRatingHandoffCoordinator()
            let registration = MovieNightPollHandoffRegistration()
            let decision = MovieNightPollCloseDecision()
            decision.update(hasChanges: model.hasChanges, isSaving: model.isSaving)
            var dismissed = false
            var navigated = false
            registration.activate(id: model.id, coordinator: handoff, close: {
                await decision.prepareForHandoff(handoff, sessionID: model.id)
            }, dismiss: { dismissed = true })
            defer { registration.deactivate() }
            handoff.request { navigated = true }
            try await dataSafetyEventually("Tabwechsel fragt vor Entwurfsverlust.") { decision.isAsking }
            handoff.cancelPending()
            decision.resolve(discard: false)
            try await dataSafetyEventually("Weiter bearbeiten beendet den Tabwechsel.") { !handoff.isTransitioning }
            #expect(!dismissed && !navigated && !handoff.checkpointFailed && !handoff.hasPendingRequest)
            #expect(handoff.activeSessionID == model.id && model.answers == draft)
            model.undoOpenDates()
            controller.blocked = model.isProtected
            #expect(model.answers.isEmpty && controller.presentationControllerShouldDismiss(presentation))
            let disk = try await f.local.loadConfirmed()
            #expect(disk.pollBallotsByGroup[f.group]?.isEmpty ?? true)
        }
    }

    @Test func invitationProtectsItsWindowUntilCancelledThenReviewStillOwnsTheDraft() async throws {
        try await withPlanningFixture { f in
            let model = MovieNightPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
                makeAuthority: { f.planningAuthority() }, now: { PollTestSupport.now })
            model.tap(.init(year: 2099, month: 1, day: 9))
            model.tap(.init(year: 2099, month: 1, day: 16))
            model.beginReview()
            let original = model.draft
            model.setInvitationEditing(true)
            let handoff = AppRatingHandoffCoordinator()
            let decision = MovieNightPollCloseDecision()
            decision.update(hasChanges: model.hasChanges, isSaving: model.blocksHandoff)
            var navigated = false
            handoff.register(id: model.id, close: {
                await decision.prepareForHandoff(handoff, sessionID: model.id)
            }, dismiss: { Issue.record("Der offene Editor darf nicht verschwinden.") })
            handoff.request { navigated = true }
            try await dataSafetyEventually("Editor behält diese Fenstersitzung.") { !handoff.isTransitioning }
            #expect(!navigated && !handoff.hasPendingRequest && !decision.isAsking)
            #expect(handoff.activeSessionID == model.id && model.protectsDismissal)
            model.setInvitationEditing(false)
            #expect(model.draft == original && model.protectsDismissal && !model.blocksHandoff)
            decision.update(hasChanges: model.hasChanges, isSaving: model.blocksHandoff)
            let close = Task { await decision.prepareToClose() }
            try await dataSafetyEventually("Vorschau erfordert Verwerfen oder Weiterbearbeiten.") { decision.isAsking }
            decision.resolve(discard: false)
            let closed = await close.value
            #expect(!closed && model.isReviewing && model.draft == original)
            handoff.didDismiss(id: model.id)
        }
    }

    @Test func activePollSaveBlocksNavigationWithoutReportingARatingCheckpointFailure() async throws {
        let decision = MovieNightPollCloseDecision()
        decision.update(hasChanges: true, isSaving: true)
        let handoff = AppRatingHandoffCoordinator()
        let id = UUID()
        var dismissed = false
        var navigated = false
        handoff.register(id: id, close: { await decision.prepareForHandoff(handoff, sessionID: id) },
            dismiss: { dismissed = true })
        handoff.request { navigated = true }
        try await dataSafetyEventually("Saving poll did not reject its close request") { !handoff.isTransitioning }
        #expect(!dismissed)
        #expect(!navigated)
        #expect(!handoff.checkpointFailed)
        #expect(!handoff.hasPendingRequest)
        #expect(!decision.isAsking)
        #expect(handoff.activeSessionID == id)
        handoff.didDismiss(id: id)
    }

    @Test func enteringInfoBeforeDetailDisappearsWaitsThenRegistersWithoutReplacingIt() async throws {
        let handoff = AppRatingHandoffCoordinator()
        let detail = MovieNightPollHandoffRegistration()
        let info = MovieNightPollHandoffRegistration()
        let detailID = UUID()
        let infoID = UUID()
        detail.activate(id: detailID, coordinator: handoff, close: { true }, dismiss: {})
        info.activate(id: infoID, coordinator: handoff, close: { true }, dismiss: {})
        #expect(detail.isRegistered)
        #expect(!info.isRegistered)
        #expect(handoff.activeSessionID == detailID)
        detail.deactivate()
        try await dataSafetyEventually("Info editor did not register after its predecessor disappeared") {
            info.isRegistered
        }
        #expect(handoff.activeSessionID == infoID)
        #expect(!detail.isRegistered)
        info.deactivate()
        #expect(handoff.activeSessionID == nil)
    }

    @Test func disappearingEditorCannotReregisterFromAnAlreadyQueuedOwnershipChange() {
        let handoff = AppRatingHandoffCoordinator()
        let ownerID = UUID()
        handoff.register(id: ownerID, close: { true }, dismiss: {})
        var queued: [@MainActor () -> Void] = []
        let waiting = MovieNightPollHandoffRegistration(schedule: { queued.append($0) })
        waiting.activate(id: UUID(), coordinator: handoff, close: { true }, dismiss: {})
        handoff.didDismiss(id: ownerID)
        waiting.deactivate()
        #expect(!queued.isEmpty)
        for action in queued { action() }
        #expect(!waiting.isRegistered)
        #expect(handoff.activeSessionID == nil)
        var calls = 0
        handoff.request { calls += 1 }
        #expect(calls == 1)
    }

    @Test func waitingPollCannotHijackAnExistingRatingCloseCheckpoint() async throws {
        let handoff = AppRatingHandoffCoordinator()
        let ratingID = UUID()
        let poll = MovieNightPollHandoffRegistration()
        var ratingCloses = 0
        var pollCloses = 0
        var ratingDismissed = false
        handoff.register(id: ratingID, close: { ratingCloses += 1; return true },
            dismiss: { ratingDismissed = true })
        poll.activate(id: UUID(), coordinator: handoff, close: { pollCloses += 1; return true }, dismiss: {})
        handoff.request {}
        try await dataSafetyEventually("Original rating checkpoint was not retained") { ratingDismissed }
        #expect(ratingCloses == 1)
        #expect(pollCloses == 0)
        #expect(handoff.activeSessionID == ratingID)
        poll.deactivate()
        handoff.didDismiss(id: ratingID)
        await Task.yield()
        #expect(!poll.isRegistered)
        #expect(handoff.activeSessionID == nil)
    }

    @Test func unchangedCloseDoesNotAskAndActiveSaveCannotClose() async {
        let decision = MovieNightPollCloseDecision()
        decision.update(hasChanges: false, isSaving: false)
        let clean = await decision.prepareToClose()
        #expect(clean)
        #expect(!decision.isAsking)
        decision.update(hasChanges: true, isSaving: true)
        let saving = await decision.prepareToClose()
        #expect(!saving)
        #expect(!decision.isAsking)
    }

    @Test func keepingInputsCancelsHeldNavigationWithoutAFalseCheckpointFailure() async throws {
        let decision = MovieNightPollCloseDecision()
        decision.update(hasChanges: true, isSaving: false)
        let handoff = AppRatingHandoffCoordinator()
        let id = UUID()
        var dismissed = false
        var navigated = false
        handoff.register(id: id, close: { await decision.prepareToClose() }, dismiss: { dismissed = true })
        handoff.request { navigated = true }
        try await dataSafetyEventually("Poll discard decision did not appear") { decision.isAsking }
        #expect(!dismissed)
        #expect(!navigated)
        handoff.cancelPending()
        decision.resolve(discard: false)
        try await dataSafetyEventually("Kept poll editor did not finish its close decision") { !handoff.isTransitioning }
        #expect(!dismissed)
        #expect(!navigated)
        #expect(!handoff.checkpointFailed)
        #expect(!handoff.hasPendingRequest)
        #expect(handoff.activeSessionID == id)
        handoff.didDismiss(id: id)
    }

    @Test func explicitDiscardStillWaitsForActualInlineRemovalAndRunsOnlyLatestNavigation() async throws {
        let decision = MovieNightPollCloseDecision()
        decision.update(hasChanges: true, isSaving: false)
        let handoff = AppRatingHandoffCoordinator()
        let id = UUID()
        var dismissals = 0
        var navigated: [String] = []
        handoff.register(id: id, close: { await decision.prepareToClose() }, dismiss: { dismissals += 1 })
        handoff.request { navigated.append("old") }
        try await dataSafetyEventually("Poll discard decision did not appear") { decision.isAsking }
        handoff.request { navigated.append("latest") }
        decision.resolve(discard: true)
        try await dataSafetyEventually("Discarded inline poll editor was not asked to close") { dismissals == 1 }
        #expect(navigated.isEmpty)
        handoff.didDismiss(id: UUID())
        #expect(navigated.isEmpty)
        handoff.didDismiss(id: id)
        handoff.didDismiss(id: id)
        #expect(navigated == ["latest"])
        #expect(handoff.activeSessionID == nil)
    }

    @Test func sharedContextWaitsForBothWindowsAndDoesNotSaveAPollAsARatingDraft() async throws {
        let registry = AppWindowRatingHandoffs()
        let first = AppRatingHandoffCoordinator()
        let second = AppRatingHandoffCoordinator()
        let firstDecision = MovieNightPollCloseDecision()
        let secondDecision = MovieNightPollCloseDecision()
        firstDecision.update(hasChanges: true, isSaving: false)
        secondDecision.update(hasChanges: true, isSaving: false)
        let firstID = UUID()
        let secondID = UUID()
        var firstDismissed = false
        var secondDismissed = false
        var changes = 0
        first.register(id: firstID, close: { await firstDecision.prepareToClose() }, dismiss: { firstDismissed = true })
        second.register(id: secondID, close: { await secondDecision.prepareToClose() }, dismiss: { secondDismissed = true })
        registry.register(windowID: UUID(), coordinator: first)
        registry.register(windowID: UUID(), coordinator: second)
        registry.request { changes += 1 }
        try await dataSafetyEventually("Both poll windows did not ask before changing shared context") {
            firstDecision.isAsking && secondDecision.isAsking
        }
        firstDecision.resolve(discard: true)
        try await dataSafetyEventually("First poll window did not begin removal") { firstDismissed }
        first.didDismiss(id: firstID)
        #expect(changes == 0)
        #expect(!secondDismissed)
        secondDecision.resolve(discard: true)
        try await dataSafetyEventually("Second poll window did not begin removal") { secondDismissed }
        second.didDismiss(id: secondID)
        #expect(changes == 1)
    }
}
