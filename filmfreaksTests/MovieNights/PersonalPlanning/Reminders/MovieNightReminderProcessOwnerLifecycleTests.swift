import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderProcessOwnerLifecycleTests {
    @Test func groupAndProfileSwitchesKeepTheOriginalExplicitCheckpoint() async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmSources()
            await r.waitUntilIdle()
            let original = try #require(r.client.pendingValues.values.first?.request)

            f.users.selectedUser = f.namesake
            f.activate("completion-other")
            await r.waitUntilIdle()

            let retained = try #require(r.client.pendingValues.values.first?.request)
            #expect(retained == original)
            let choices = try r.preferences.snapshot()
            #expect(choices.map(\.key) == [r.key])
            #expect(retained.payload.recipientID == f.member.id)
        }
    }

    @Test func accountRoundTripRequiresFreshMatchingNightAndMemberProofs() async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmSources()
            await r.waitUntilIdle()
            let originalSnapshot = try r.preferences.snapshot()
            let originalChoice = try #require(originalSnapshot.first?.choiceID)

            r.owner.accountDidChange()
            f.nights.invalidateRefreshSession()
            f.users.invalidateRefreshSession()
            r.groups.invalidateDiscoverySession()
            _ = await r.groups.refresh()
            await r.waitUntilIdle()
            #expect(r.client.pendingValues.isEmpty)
            let suspendedSnapshot = try r.preferences.snapshot()
            let suspended = try #require(suspendedSnapshot.first)
            #expect(suspended.choiceID == originalChoice)
            #expect(suspended.endReason == nil)

            r.confirmNight()
            await r.waitUntilIdle()
            #expect(r.client.pendingValues.isEmpty)
            r.confirmMembers()
            await r.waitUntilIdle()
            #expect(r.client.pendingValues.count == 1)
            #expect(r.client.pendingValues.values.first?.request?.payload.choiceID == originalChoice)
        }
    }

    @Test func missingLegacySourceProofDisplacesArchiveBeforeImmediateGroupSwitch() async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmSources()
            await r.waitUntilIdle()

            r.confirmNight(confirmedEventIDs: [])
            f.activate("completion-other")
            await r.waitUntilIdle()

            #expect(r.client.pendingValues.isEmpty)
            let choiceSnapshot = try r.preferences.snapshot()
            let choice = try #require(choiceSnapshot.first)
            #expect(choice.endReason == nil)
            let trust = try r.ledger.read()
            #expect(!trust.checkpoints.contains { $0.key == r.key })
        }
    }

    @Test func currentDeclineIsCheckpointedBeforeImmediateGroupSwitch() async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmSources()
            await r.waitUntilIdle()

            f.nights.responsesByGroup[f.group] = [try PlanningTestSupport.bound(.declined,
                event: r.event, userID: f.member.id)]
            f.activate("completion-other")
            await r.waitUntilIdle()

            #expect(r.client.pendingValues.isEmpty)
            let choiceSnapshot = try r.preferences.snapshot()
            let choice = try #require(choiceSnapshot.first)
            #expect(choice.evidence?.state == .declined)
            #expect(choice.endReason == nil)
        }
    }

    @Test func newFactsForAnUnselectedGroupInvalidateItsOldArchive() async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmSources()
            await r.waitUntilIdle()
            let originalSnapshot = try r.preferences.snapshot()
            let original = try #require(r.client.pendingValues.values.first?.request)
            let opening = try #require(MovieNightReminderOpeningContext(
                requestID: original.id, payload: original.payload))
            f.activate("completion-other")
            await r.waitUntilIdle()
            #expect(r.client.pendingValues.count == 1)
            let originalAddCount = r.client.addCount

            var changed = r.event
            changed.note = "Ein inzwischen neuer Quellenstand"
            f.nights.eventsByGroup[f.group] = [changed]
            await r.waitUntilIdle()

            #expect(r.client.pendingValues.isEmpty)
            let choiceSnapshot = try r.preferences.snapshot()
            let choice = try #require(choiceSnapshot.first)
            #expect(choice.endReason == nil)
            // Keep the original confirmed choice, but revoke its archived
            // source proof and expose the unknown state in the current plan.
            #expect(choiceSnapshot == originalSnapshot)
            let plan = try #require(r.owner.reconciler.state.plan)
            let outcome = try #require(plan.outcomes.first { $0.key == r.key })
            #expect(outcome.state == .temporary)
            #expect(plan.requests.isEmpty)
            #expect(r.owner.reconciler.state.phase == .blocked)
            #expect(r.owner.reconciler.state.confirmedPending.isEmpty)
            #expect(r.owner.failedNightGroups.contains(f.group))
            #expect(r.client.addCount == originalAddCount)
            let trust = try r.ledger.read()
            #expect(!trust.checkpoints.contains { $0.key == r.key })
            #expect(!r.owner.permitsReminderPresentation(opening))
            #expect(!r.owner.openingCheck(opening, requireCurrentTarget: true).permitsOpening)

            r.owner.requestReconcile()
            await r.waitUntilIdle()
            #expect(r.client.pendingValues.isEmpty)
            #expect(r.client.addCount == originalAddCount)
            let repeated = try #require(r.owner.reconciler.state.plan)
            #expect(repeated.outcomes.first { $0.key == r.key }?.state == .temporary)
            #expect(repeated.requests.isEmpty)
        }
    }

    @Test func localTermRevisionIsCheckpointedBeforeImmediateGroupSwitch() async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmSources()
            await r.waitUntilIdle()
            let original = try #require(r.client.pendingValues.values.first?.request)
            var shifted = r.event
            shifted.proposedStart = shifted.proposedStart.addingTimeInterval(600)
            let operation = UUID()
            let term = try MovieNightTermIdentity(groupID: f.group, eventID: shifted.id,
                revisionID: operation, start: shifted.proposedStart)
            shifted.planningPayload = try MovieNightPlanningPayload(MovieNightPlanningState(
                term: term, operationID: operation))
            shifted.schedulingPayload = try MovieNightPlanningPayload(MovieNightSchedulingState(
                kind: .established, term: term, operationID: UUID(), memberID: f.member.id,
                memberName: f.member.name, changedAt: shifted.createdAt))

            f.nights.eventsByGroup[f.group] = [shifted]
            f.activate("completion-other")
            await r.waitUntilIdle()

            let latest = try #require(r.client.pendingValues.values.first?.request)
            #expect(latest.id == original.id)
            #expect(latest.fireDate == original.fireDate.addingTimeInterval(600))
            #expect(latest.payload.term == term)
            #expect(latest.payload.scheduleGeneration > original.payload.scheduleGeneration)
        }
    }

    @Test func acknowledgedLocalEventExtendsLegacyReadBasisAndKeepsItsNewOptInAcrossASwitch() async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmNight(confirmedEventIDs: [])
            r.confirmMembers()
            await r.waitUntilIdle()
            var event = f.nights.proposeEvent(groupId: f.group,
                proposedStart: r.event.proposedStart.addingTimeInterval(600),
                proposerUserId: f.member.id, proposerName: f.member.name)
            event.schedulingPayload = try MovieNightPlanningPayload(MovieNightSchedulingState(
                kind: .established, term: event.termIdentity(), operationID: UUID(),
                memberID: f.member.id, memberName: f.member.name, changedAt: r.now))
            f.nights.eventsByGroup[f.group] = [r.event, event]
            r.owner.receive(.localEventChanged(groupID: f.group, eventID: event.id))
            let key = MovieNightReminderKey(groupID: f.group, memberID: f.member.id, eventID: event.id)
            let admission = try ReminderStorageAdmission(key: key, event: event)
            let facts = MovieNightReminderSourceFacts(event: event, responses: [],
                memberIDs: Set(f.users.users.map(\.id)), groupName: "Unser Club", memberName: f.member.name)

            _ = try await r.preferences.set(MovieNightReminderCommand(operationID: UUID(), key: key,
                leadTime: .twoHours), admission: admission, source: .available(facts), now: r.now)
            f.activate("completion-other")
            await r.waitUntilIdle()

            let pending = r.client.pendingValues.values.compactMap(\.request)
            #expect(pending.map { $0.payload.key } == [key])
            #expect(pending.first?.fireDate == event.proposedStart.addingTimeInterval(-7_200))
        }
    }
}
