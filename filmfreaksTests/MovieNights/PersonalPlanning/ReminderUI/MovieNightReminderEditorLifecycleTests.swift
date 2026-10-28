import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderEditorLifecycleTests {
    @Test func restoringAnEndedEveningDoesNotReactivateUntilAnExplicitSave() async throws {
        let f = try ReminderUIFixture()
        _ = try await f.preferences.set(f.values.command(.twoHours), admission: f.admission,
            source: f.source, now: f.values.now)
        await f.reconciler.waitUntilIdle()
        let original = try #require(f.preferences.snapshot().first)
        _ = try f.preferences.reconcileConfirmed(sources: [original.key: .removed], now: f.values.now)
        let ended = try #require(f.preferences.snapshot().first)
        #expect(ended.endReason == .removed)
        let model = try MovieNightReminderEditorModel(admission: f.admission, services: f.services)
        #expect(model.selection == .off)
        #expect(model.savedChoice?.leadTime == .twoHours)
        #expect(model.status?.kind == .ended)
        #expect(try f.preferences.snapshot().first?.endReason == .removed)
        model.setSelection(.twoHours)
        #expect(model.isDirty)
        #expect(try f.preferences.snapshot().first?.choiceID == ended.choiceID)
        await model.save()
        await f.reconciler.waitUntilIdle()
        let reactivated = try #require(f.preferences.snapshot().first)
        #expect(reactivated.endReason == nil)
        #expect(reactivated.leadTime == .twoHours)
        #expect(reactivated.choiceID != ended.choiceID)
        #expect(reactivated.generation > ended.generation)
        #expect(!model.isDirty)
        #expect(f.reconciler.state.confirmedPending.count == 1)
    }

    @Test(arguments: [MovieNightReminderState.proposal, .declined])
    func anExistingPausedWishCanBeExplicitlyTurnedOff(state: MovieNightReminderState) async throws {
        let f = try ReminderUIFixture()
        _ = try await f.preferences.set(f.values.command(.twoHours), admission: f.admission,
            source: f.source, now: f.values.now)
        await f.reconciler.waitUntilIdle()
        var event = f.values.event
        let responses: [MovieNightResponse]
        if state == .proposal {
            event.schedulingPayload = nil
            responses = []
        } else {
            responses = [try PlanningTestSupport.bound(.declined, event: event, userID: f.values.key.memberID)]
        }
        let source = MovieNightReminderSource.available(MovieNightReminderSourceFacts(event: event,
            responses: responses, memberIDs: [f.values.key.memberID], groupName: "Club", memberName: "Alex"))
        f.source = source
        f.requestReconcile()
        await f.reconciler.waitUntilIdle()
        #expect(f.reconciler.state.plan?.outcomes.first?.state == state)
        let admission = try ReminderStorageAdmission(key: f.values.key, event: event)
        let model = try MovieNightReminderEditorModel(admission: admission, services: f.services)
        #expect(model.status?.kind == .paused)
        model.setSelection(.off)
        await model.save()
        await f.reconciler.waitUntilIdle()
        #expect(model.issue == nil)
        #expect(model.savedChoice?.leadTime == .off)
        #expect(model.savedChoice?.endReason == .disabled)
        #expect(!model.isDirty)
        #expect(f.reconciler.state.plan?.requests.isEmpty == true)
        #expect(f.reconciler.state.confirmedPending.isEmpty)
    }
}
