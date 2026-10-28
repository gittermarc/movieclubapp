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
}
