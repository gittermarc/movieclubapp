import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderProjectionTests {
    @Test func overviewSeparatesSameNamedProfilesByExactUUIDAndGroup() async throws {
        let f = try ReminderUIFixture()
        let otherProfile = try ReminderStorageFixture(group: f.values.key.groupID,
            member: UUID(), eventID: f.values.key.eventID)
        let otherGroup = try ReminderStorageFixture(group: "another-club",
            member: f.values.key.memberID, eventID: f.values.key.eventID)
        let preferences = MovieNightReminderPreferenceStore(persistence: MovieNightReminderMemoryPersistence())
        for value in [f.values, otherProfile, otherGroup] {
            _ = try await preferences.set(value.command(), admission: value.admission,
                source: value.source, now: value.now)
        }
        var services = f.services
        services.preferences = preferences
        let projection = MovieNightReminderProjectionModel()
        projection.observe(groupID: f.values.key.groupID, memberID: f.values.key.memberID, services: services)
        #expect(projection.rows.map(\.key) == [f.values.key])
        projection.observe(groupID: otherProfile.key.groupID, memberID: otherProfile.key.memberID, services: services)
        #expect(projection.rows.map(\.key) == [otherProfile.key])
        projection.observe(groupID: otherGroup.key.groupID, memberID: otherGroup.key.memberID, services: services)
        #expect(projection.rows.map(\.key) == [otherGroup.key])
        projection.observe(groupID: nil, memberID: nil, services: services)
        #expect(projection.rows.isEmpty)
        #expect(try preferences.snapshot().count == 3)
    }

    @Test func anOldSystemGenerationIsNeverShownAsTheCurrentSuccess() async throws {
        let f = try ReminderUIFixture()
        _ = try await f.preferences.set(f.values.command(), admission: f.admission,
            source: f.source, now: f.values.now)
        await f.reconciler.waitUntilIdle()
        let plan = try #require(f.reconciler.state.plan)
        let request = try #require(plan.requests.first)
        var changedChoice = try #require(plan.choices.first)
        changedChoice.generation += 1
        let system = MovieNightReminderSystemState(phase: .synchronized, authorization: .authorized,
            plan: plan, successfulAdds: [MovieNightReminderDeliveryReceipt(requestID: request.id,
                payload: request.payload, confirmedAt: f.values.now)], confirmedPending: [request],
            pendingObservedAt: f.values.now)
        let stale = MovieNightReminderStatus.project(choice: changedChoice, system: system,
            permission: .known(.authorized))
        #expect(stale.kind == .saved)
        #expect(stale.title != "Beim System hinterlegt")
    }

    @Test func quietAuthorizationAndPendingEvidenceDoNotPromiseAnAudibleDelivery() async throws {
        let f = try ReminderUIFixture()
        _ = try await f.preferences.set(f.values.command(), admission: f.admission,
            source: f.source, now: f.values.now)
        await f.reconciler.waitUntilIdle()
        let plan = try #require(f.reconciler.state.plan)
        let choice = try #require(plan.choices.first)
        let request = try #require(plan.requests.first)
        let system = MovieNightReminderSystemState(phase: .synchronized, authorization: .provisional,
            plan: plan, confirmedPending: [request], pendingObservedAt: f.values.now)
        let status = MovieNightReminderStatus.project(choice: choice, system: system,
            permission: .known(.provisional))
        #expect(status.kind == .scheduled)
        #expect(status.detail.contains("leise"))
        #expect(status.detail.contains("nicht garantiert"))
    }

    @Test func pausedElapsedDeferredAndMissingPermissionRemainDifferent() async throws {
        let f = try ReminderUIFixture()
        _ = try await f.preferences.set(f.values.command(), admission: f.admission,
            source: f.source, now: f.values.now)
        await f.reconciler.waitUntilIdle()
        let choice = try #require(f.preferences.snapshot().first)
        let deferred = try MovieNightReminderPlanner(now: f.values.now).plan(choices: [choice],
            sources: [choice.key: f.source], nonOwnedPendingCount: MovieNightReminderPlanner.desiredPendingLimit)
        let deferredChoice = try #require(deferred.choices.first)
        #expect(MovieNightReminderStatus.project(choice: deferredChoice,
            system: MovieNightReminderSystemState(plan: deferred), permission: .known(.authorized)).kind == .deferred)
        let paused = try MovieNightReminderPlanner(now: f.values.now).plan(choices: [choice],
            sources: [choice.key: .unresolved(.temporary)])
        let pausedChoice = try #require(paused.choices.first)
        #expect(MovieNightReminderStatus.project(choice: pausedChoice,
            system: MovieNightReminderSystemState(plan: paused), permission: .known(.authorized)).kind == .paused)
        let elapsed = try MovieNightReminderPlanner(now: f.values.event.proposedStart.addingTimeInterval(-1)).plan(
            choices: [choice], sources: [choice.key: f.source])
        let elapsedChoice = try #require(elapsed.choices.first)
        #expect(MovieNightReminderStatus.project(choice: elapsedChoice,
            system: MovieNightReminderSystemState(plan: elapsed), permission: .known(.authorized)).kind == .elapsed)
        #expect(MovieNightReminderStatus.project(choice: choice, system: f.reconciler.state,
            permission: .known(.denied)).kind == .permissionMissing)
        #expect(MovieNightReminderStatus.project(choice: choice, system: f.reconciler.state,
            permission: .failed("Temporary")).kind == .permissionUnreadable)
    }
}
