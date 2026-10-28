import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderOpeningOwnerTests {
    @Test func validColdTapWaitsForActualLocalLoadAndThenUsesFreshSources() async throws {
        try await withPlanningFixture { f in
            let fixture = try await ReminderOwnerFixture(f)
            fixture.confirmSources()
            await fixture.waitUntilIdle()
            let request = try #require(fixture.client.pendingValues.values.first?.request)
            let context = try #require(MovieNightReminderOpeningContext(requestID: request.id, payload: request.payload))
            f.nights.isLoaded = false
            #expect(fixture.owner.openingCheck(context) == .waitingForLocalStore)
            f.nights.isLoaded = true
            fixture.confirmSources()
            #expect(fixture.owner.openingCheck(context) == .ready)
            #expect(fixture.owner.openingCheck(context, requireCurrentTarget: true) == .ready)
            f.nights.isLoaded = false
            f.nights.localPersistenceError = "Kontrollierter lokaler Lesefehler"
            let failed = fixture.owner.openingCheck(context)
            #expect(failed != .waitingForLocalStore)
            #expect(failed.message != nil)
        }
    }

    @Test func anotherShownGroupDoesNotInvalidateExplicitPersonalForegroundWish() async throws {
        try await withPlanningFixture { f in
            let fixture = try await ReminderOwnerFixture(f)
            fixture.confirmSources()
            await fixture.waitUntilIdle()
            let request = try #require(fixture.client.pendingValues.values.first?.request)
            let context = try #require(MovieNightReminderOpeningContext(requestID: request.id, payload: request.payload))
            f.activate("completion-other")
            await fixture.waitUntilIdle()
            #expect(fixture.owner.permitsReminderPresentation(context))
            #expect(fixture.owner.openingCheck(context) == .ready)
            #expect(!fixture.owner.openingCheck(context, requireCurrentTarget: true).permitsOpening)
        }
    }

    @Test func wrongSameNameProfileAndAuthoritativelyRemovedMemberCannotOpen() async throws {
        try await withPlanningFixture { f in
            let fixture = try await ReminderOwnerFixture(f)
            fixture.confirmSources()
            await fixture.waitUntilIdle()
            let request = try #require(fixture.client.pendingValues.values.first?.request)
            let context = try #require(MovieNightReminderOpeningContext(requestID: request.id, payload: request.payload))
            var wrong = f.member
            wrong.id = UUID()
            f.users.users.append(wrong)
            f.users.selectedUser = wrong
            let result = fixture.owner.openingCheck(context, requireCurrentTarget: true)
            if case .profileRequired = result {} else { Issue.record("The same name is not the reminder recipient UUID") }
            f.users.selectedUser = f.member
            fixture.confirmMembers(ids: [wrong.id])
            #expect(!fixture.owner.openingCheck(context, requireCurrentTarget: true).permitsOpening)
            #expect(!fixture.owner.permitsReminderPresentation(context))
        }
    }

    @Test func postRefreshAbsenceIsTerminalAndNeverReconstructsThePayloadEvent() async throws {
        try await withPlanningFixture { f in
            let fixture = try await ReminderOwnerFixture(f)
            fixture.confirmSources()
            await fixture.waitUntilIdle()
            let request = try #require(fixture.client.pendingValues.values.first?.request)
            let context = try #require(MovieNightReminderOpeningContext(requestID: request.id, payload: request.payload))
            f.nights.eventsByGroup[f.group] = []
            fixture.confirmNight(confirmedEventIDs: [])
            #expect(!fixture.owner.openingCheck(context, requireCurrentTarget: true).permitsOpening)
            #expect(f.nights.eventsByGroup[f.group]?.isEmpty == true)
        }
    }

    @Test func suspendedUnselectedTargetCanReachVerifiedRefreshButCannotNavigateWithoutFreshProof() async throws {
        try await withPlanningFixture { f in
            let fixture = try await ReminderOwnerFixture(f)
            fixture.confirmSources()
            await fixture.waitUntilIdle()
            let request = try #require(fixture.client.pendingValues.values.first?.request)
            let context = try #require(MovieNightReminderOpeningContext(requestID: request.id, payload: request.payload))
            f.activate("completion-other")
            await fixture.waitUntilIdle()
            try fixture.ledger.suspendForAccountChange()
            #expect(fixture.owner.openingCheck(context) == .ready)
            #expect(!fixture.owner.openingCheck(context, requireCurrentTarget: true).permitsOpening)
            #expect(!fixture.owner.permitsReminderPresentation(context))
            fixture.owner.accountSuspensionNeedsWrite = true
            #expect(!fixture.owner.openingCheck(context).permitsOpening)
        }
    }

    @Test func failedPreferenceCheckpointCannotAuthorizeAnOldReceiptFromRetainedReadBases() async throws {
        try await withPlanningFixture { f in
            let fixture = try await ReminderOwnerFixture(f)
            fixture.confirmSources()
            await fixture.waitUntilIdle()
            let originalSnapshot = try fixture.preferences.snapshot()
            let original = try #require(fixture.client.pendingValues.values.first?.request)
            let opening = try #require(MovieNightReminderOpeningContext(
                requestID: original.id, payload: original.payload))
            #expect(fixture.owner.openingCheck(opening, requireCurrentTarget: true) == .ready)

            fixture.preferencePersistence.failSave = true
            var changed = fixture.event
            changed.note = "Quellenänderung mit zunächst fehlgeschlagenem Checkpoint"
            f.nights.eventsByGroup[f.group] = [changed]
            await fixture.waitUntilIdle()

            let blockedSnapshot = try fixture.preferences.snapshot()
            #expect(blockedSnapshot == originalSnapshot)
            #expect(fixture.owner.nightBasis != nil)
            #expect(fixture.owner.memberBasis != nil)
            #expect(fixture.owner.failedNightGroups.contains(f.group))
            let trust = try fixture.ledger.read()
            #expect(!trust.checkpoints.contains { $0.key == fixture.key })
            let plan = try #require(fixture.owner.reconciler.state.plan)
            #expect(plan.outcomes.first { $0.key == fixture.key }?.state == .temporary)
            #expect(plan.requests.isEmpty)
            #expect(fixture.client.pendingValues.isEmpty)
            // Preflight may request the existing verified recovery refresh;
            // final admission must still reject the unconfirmed source.
            #expect(fixture.owner.openingCheck(opening) == .ready)
            #expect(!fixture.owner.permitsReminderPresentation(opening))
            let blocked = fixture.owner.openingCheck(opening, requireCurrentTarget: true)
            if case .temporarilyUnavailable = blocked {} else {
                Issue.record("Retained read bases must not bypass a failed durable checkpoint")
            }

            fixture.preferencePersistence.failSave = false
            fixture.confirmNight()
            await fixture.waitUntilIdle()

            let recovered = try #require(fixture.client.pendingValues.values.first?.request)
            #expect(recovered.message.note == changed.note)
            #expect(recovered.payload.choiceID == original.payload.choiceID)
            #expect(recovered.payload.scheduleGeneration > original.payload.scheduleGeneration)
            #expect(!fixture.owner.failedNightGroups.contains(f.group))
            #expect(!fixture.owner.openingCheck(opening, requireCurrentTarget: true).permitsOpening)
            let current = try #require(MovieNightReminderOpeningContext(
                requestID: recovered.id, payload: recovered.payload))
            #expect(fixture.owner.openingCheck(current, requireCurrentTarget: true) == .ready)
            #expect(fixture.owner.permitsReminderPresentation(current))
        }
    }
}
