import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderEditorModelTests {
    @Test func changingASelectionDoesNotOptInAndDirtyCancelRequiresADecision() throws {
        let f = try ReminderUIFixture()
        let model = try MovieNightReminderEditorModel(admission: f.admission, services: f.services)
        #expect(model.selection == .off)
        model.setSelection(.twoHours)
        #expect(model.isDirty)
        #expect(try f.preferences.snapshot().isEmpty)
        #expect(f.reconcileRequests == 0)
        #expect(!model.requestClose())
        #expect(model.showsDiscardConfirmation)
        model.keepEditing()
        #expect(model.selection == .twoHours)
        #expect(model.isDirty)
        var closeCount = 0
        model.onClose = { closeCount += 1 }
        model.discardAndClose()
        #expect(closeCount == 1)
        #expect(try f.preferences.snapshot().isEmpty)
    }

    @Test func durablePreferenceAndActualHeldSystemAddRemainSeparate() async throws {
        let f = try ReminderUIFixture()
        _ = await f.permissions.refreshSettings()
        f.client.holdNextAdd = true
        let model = try MovieNightReminderEditorModel(admission: f.admission, services: f.services)
        model.setSelection(.twoHours)
        await model.save()
        await f.client.waitForHeldAdd()
        #expect(try f.preferences.snapshot().first?.leadTime == .twoHours)
        #expect(!model.isDirty)
        #expect(model.status?.kind != .accepted)
        #expect(model.status?.kind != .scheduled)
        #expect(model.feedback?.contains("dauerhaft gespeichert") == true)
        f.client.finishAdd()
        await f.reconciler.waitUntilIdle()
        #expect(model.status?.kind == .scheduled)
        #expect(f.reconciler.state.confirmedPending.count == 1)
    }

    @Test func failedAddKeepsThePreferenceAndExplicitRetryCanRecover() async throws {
        let f = try ReminderUIFixture()
        f.client.rejectAdds = true
        _ = await f.permissions.refreshSettings()
        let model = try MovieNightReminderEditorModel(admission: f.admission, services: f.services)
        model.setSelection(.thirtyMinutes)
        await model.save()
        await f.reconciler.waitUntilIdle()
        #expect(model.status?.kind == .failed)
        let stored = try #require(f.preferences.snapshot().first)
        #expect(stored.leadTime == .thirtyMinutes)
        f.client.rejectAdds = false
        await model.retrySystem()
        await f.reconciler.waitUntilIdle()
        #expect(model.status?.kind == .scheduled)
        #expect(try f.preferences.snapshot().first?.choiceID == stored.choiceID)
    }

    @Test func readBackFailureKeepsInputAndRetryDoesNotCreateANewChoice() async throws {
        let f = try ReminderUIFixture()
        f.persistence.failReadAfterSave = true
        let model = try MovieNightReminderEditorModel(admission: f.admission, services: f.services)
        model.setSelection(.twentyFourHours)
        await model.save()
        #expect(model.selection == .twentyFourHours)
        #expect(model.isDirty)
        #expect(model.issue != nil)
        #expect(model.feedback == nil)
        let committed = try #require(f.preferences.snapshot().first)
        f.persistence.failReadAfterSave = false
        await model.save()
        await f.reconciler.waitUntilIdle()
        #expect(!model.isDirty)
        #expect(try f.preferences.snapshot().first?.choiceID == committed.choiceID)
        #expect(try f.preferences.snapshot().count == 1)
    }

    @Test func turningOffStoresTheWishBeforeAHeldSystemRemovalIsConfirmed() async throws {
        let f = try ReminderUIFixture()
        _ = await f.permissions.refreshSettings()
        let model = try MovieNightReminderEditorModel(admission: f.admission, services: f.services)
        model.setSelection(.twoHours)
        await model.save()
        await f.reconciler.waitUntilIdle()
        #expect(model.status?.kind == .scheduled)
        f.client.holdNextRemove = true
        model.setSelection(.off)
        await model.save()
        await f.client.waitForHeldRemove()
        #expect(try f.preferences.snapshot().first?.leadTime == .off)
        #expect(model.status?.kind == .off)
        #expect(model.status?.detail.contains("noch nicht bestätigt") == true)
        #expect(f.client.pendingValues.count == 1)
        f.client.finishRemove()
        await f.reconciler.waitUntilIdle()
        #expect(f.client.pendingValues.isEmpty)
        #expect(model.status?.detail.contains("keinen passenden offenen Hinweis") == true)
    }

    @Test func retiringTheOriginalProfilePreventsANewSaveAfterARoundTrip() async throws {
        let f = try ReminderUIFixture()
        let model = try MovieNightReminderEditorModel(admission: f.admission, services: f.services)
        model.setSelection(.twoHours)
        f.admission.invalidate()
        await model.save()
        #expect(try f.preferences.snapshot().isEmpty)
        #expect(f.reconcileRequests == 0)
        #expect(model.feedback == nil)
    }

    @Test func acceptedWishSurvivesRetirementWithoutSuccessInTheOldForm() async throws {
        let f = try ReminderUIFixture()
        f.client.holdNextAdd = true
        _ = await f.permissions.refreshSettings()
        let presenter = MovieNightReminderPresentationModel()
        presenter.request(admission: f.admission, services: f.services, handoff: nil)
        let presentation = try #require(presenter.presentation)
        presenter.editorDidAppear(token: presentation.id)
        presentation.session.setSelection(.twoHours)
        await presentation.session.save()
        await f.client.waitForHeldAdd()
        f.admission.invalidate()
        #expect(presenter.presentation == nil)
        #expect(presenter.feedback == nil)
        #expect(!presentation.session.isValid)
        f.client.finishAdd()
        await f.reconciler.waitUntilIdle()
        #expect(try f.preferences.snapshot().first?.key == f.values.key)
        #expect(try f.preferences.snapshot().first?.leadTime == .twoHours)
        #expect(presenter.feedback == nil)
        #expect(presentation.session.feedback == nil)
        presenter.didDismiss(token: presentation.id)
    }
}
