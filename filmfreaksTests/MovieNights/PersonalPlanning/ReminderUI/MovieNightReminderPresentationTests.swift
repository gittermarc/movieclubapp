import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderPresentationTests {
    @Test func formWaitsForActualRatingCheckpointAndSheetEnd() async throws {
        let f = try ReminderUIFixture()
        let presenter = MovieNightReminderPresentationModel()
        let handoff = AppRatingHandoffCoordinator()
        let ratingToken = UUID()
        var checkpointCount = 0
        var dismissCount = 0
        #expect(handoff.register(id: ratingToken, close: {
            checkpointCount += 1
            return true
        }, dismiss: { dismissCount += 1 }))
        presenter.request(admission: f.admission, services: f.services, handoff: handoff)
        try await dataSafetyEventually("The rating checkpoint did not complete") { dismissCount == 1 }
        #expect(checkpointCount == 1)
        #expect(presenter.presentation == nil)
        #expect(presenter.isBusy)
        handoff.didDismiss(id: UUID())
        #expect(presenter.presentation == nil)
        handoff.didDismiss(id: ratingToken)
        let token = try #require(presenter.presentation?.id)
        presenter.editorDidAppear(token: token)
        #expect(handoff.activeSessionID == token)
        presenter.requestDismissal()
        #expect(presenter.isBusy)
        presenter.didDismiss(token: token)
        #expect(!presenter.isBusy)
    }

    @Test func dirtyNavigationRequiresExplicitDiscardAndActualInnerAndOuterEnds() async throws {
        let f = try ReminderUIFixture()
        let presenter = MovieNightReminderPresentationModel()
        let handoff = AppRatingHandoffCoordinator()
        var ownership: [Bool] = []
        var outerCompletion: UUID?
        presenter.request(admission: f.admission, services: f.services, handoff: handoff,
            ownership: { ownership.append($0) }, finishHandoff: { token, _ in outerCompletion = token })
        let presentation = try #require(presenter.presentation)
        presenter.editorDidAppear(token: presentation.id)
        presentation.session.setSelection(.twoHours)
        var navigated = false
        handoff.request { navigated = true }
        try await dataSafetyEventually("A dirty reminder form did not request a decision") {
            handoff.checkpointFailed
        }
        #expect(presentation.session.showsDiscardConfirmation)
        #expect(!navigated)
        #expect(presenter.presentation?.id == presentation.id)
        presentation.session.discardAndClose()
        try await dataSafetyEventually("Discard did not release the reminder sheet") {
            presenter.presentation == nil
        }
        #expect(!navigated)
        #expect(presenter.isBusy)
        presenter.didDismiss(token: UUID())
        #expect(outerCompletion == nil)
        presenter.didDismiss(token: presentation.id)
        #expect(outerCompletion == presentation.id)
        #expect(!navigated)
        #expect(ownership == [true, false])
        handoff.didDismiss(id: presentation.id)
        #expect(navigated)
        #expect(try f.preferences.snapshot().isEmpty)
    }

    @Test func keepEditingCancelsHeldNavigationAndPreservesSelection() async throws {
        let f = try ReminderUIFixture()
        let presenter = MovieNightReminderPresentationModel()
        let handoff = AppRatingHandoffCoordinator()
        presenter.request(admission: f.admission, services: f.services, handoff: handoff)
        let presentation = try #require(presenter.presentation)
        presenter.editorDidAppear(token: presentation.id)
        presentation.session.setSelection(.twentyFourHours)
        var navigated = false
        handoff.request { navigated = true }
        try await dataSafetyEventually("Dirty form did not block navigation") { handoff.checkpointFailed }
        presentation.session.keepEditing()
        #expect(!handoff.hasPendingRequest)
        #expect(!navigated)
        #expect(presentation.session.selection == .twentyFourHours)
        #expect(presenter.presentation?.id == presentation.id)
        #expect(try f.preferences.snapshot().isEmpty)
        presentation.session.discardAndClose()
        presenter.didDismiss(token: presentation.id)
    }

    @Test func retirementDuringRatingHandoffCannotPresentAfterTheOldSheetEnds() async throws {
        let f = try ReminderUIFixture()
        let presenter = MovieNightReminderPresentationModel()
        let handoff = AppRatingHandoffCoordinator()
        let oldToken = UUID()
        var closeRequested = false
        #expect(handoff.register(id: oldToken, close: { true }, dismiss: { closeRequested = true }))
        presenter.request(admission: f.admission, services: f.services, handoff: handoff)
        try await dataSafetyEventually("The rating sheet was not asked to close") { closeRequested }
        f.admission.invalidate()
        handoff.didDismiss(id: oldToken)
        #expect(presenter.presentation == nil)
        #expect(!presenter.isBusy)
        #expect(presenter.feedback == nil)
        #expect(try f.preferences.snapshot().isEmpty)
    }
}
