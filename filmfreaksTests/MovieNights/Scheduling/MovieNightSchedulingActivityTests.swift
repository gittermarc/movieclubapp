import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightSchedulingActivityTests {
    @Test func unanimousReleasePersistsAnAutomaticScheduledActivityWhenRawStatusDoesNotChange() async throws {
        let resources = DataSafetyResources(component: "scheduling-release-activity")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event(status: .open)
        let responses = try SchedulingTestSupport.responses(event)
        var original = CompletionTestData.snapshot([event])
        original.responsesByGroup[event.groupId] = responses
        try await local.commitSnapshot(original)
        let establish = SchedulingTestSupport.command(event)
        let first = try await PlanningTestSupport.commit(.change(establish), to: local, actor: event.proposerUserId)
        let fixed = try #require(first.record?.event)
        let release = SchedulingTestSupport.command(fixed, action: .release(automaticStatus: .scheduled))
        let receipt = try await PlanningTestSupport.commit(.change(release), to: local, actor: event.proposerUserId)
        let released = try #require(receipt.record?.event)
        let releasedActivity = try #require(receipt.record?.activity)
        #expect(fixed.status == .scheduled)
        #expect(released.status == .scheduled)
        #expect(!released.hasExplicitScheduling)
        #expect(releasedActivity.newStatus == .scheduled)
        #expect(releasedActivity.editSummary()?.contains("weiterhin automatisch geplant") == true)
        #expect(releasedActivity.editSummary()?.contains("wieder ein Vorschlag") == false)
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let disk = try await restarted.loadConfirmed()
        let persisted = try #require(activity(for: release.operationID, in: disk.planningRecords))
        #expect(persisted == releasedActivity)
        #expect(disk.responsesByGroup[event.groupId] == responses)
    }

    @Test func schedulingActivitiesUseTheRealReceiptJournalAndSurviveRetryAndRestart() async throws {
        try await withMovieNightEditFixture(cloudQueues: true) { f in
            let initial = try f.currentPlanningEvent()
            let establish = MovieNightEventChange(baseline: initial, scheduling: .establish,
                requestedAt: f.control.instant)
            let first = await f.nights.establish(establish, authority: f.planningAuthority())
            let pending: MovieNightPlanningOutcome = .acceptedPendingSync(establish.operationID)
            #expect(first == pending)
            let fixed = try f.currentPlanningEvent()
            let automatic = f.nights.automaticStatusAfterRelease(for: fixed,
                members: Set(f.users.users.map(\.id)))
            #expect(automatic == .open)
            let release = MovieNightEventChange(baseline: fixed,
                scheduling: .release(automaticStatus: automatic), requestedAt: f.control.instant.addingTimeInterval(1))
            let released = await f.nights.release(release, authority: f.planningAuthority())
            let releasedPending: MovieNightPlanningOutcome = .acceptedPendingSync(release.operationID)
            #expect(released == releasedPending)
            let snapshot = try await f.local.loadConfirmed()
            let establishedActivity = try #require(activity(for: establish.operationID, in: snapshot.planningRecords))
            let releasedActivity = try #require(activity(for: release.operationID, in: snapshot.planningRecords))
            #expect(establishedActivity.titleText == "Termin festgelegt")
            #expect(establishedActivity.editVerb == "hat den Termin festgelegt")
            #expect(establishedActivity.editSummary()?.contains("Niemandem") == true)
            #expect(releasedActivity.titleText == "Festlegung aufgehoben")
            #expect(releasedActivity.editSummary()?.contains("wieder ein Vorschlag") == true)
            #expect(establishedActivity.editDetails == nil)
            #expect(establishedActivity.schedulingDetails?.action == .established)
            #expect(releasedActivity.schedulingDetails?.action == .released)
            let entries = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let queuedEstablish = try #require(MovieNightEditActivityTestLookup.planningRecord(
                for: establish.operationID, groupID: f.group, eventID: initial.id, in: entries))
            #expect(queuedEstablish.activity == establishedActivity)
            await f.restart()
            let retry = await f.nights.establish(establish, authority: f.planningAuthority())
            #expect(retry == pending)
            let retryRelease = await f.nights.release(release, authority: f.planningAuthority())
            #expect(retryRelease == releasedPending)
            let after = try await f.local.loadConfirmed()
            #expect(after.planningRecords.count == snapshot.planningRecords.count)
            #expect(activity(for: establish.operationID, in: after.planningRecords) == establishedActivity)
            #expect(activity(for: release.operationID, in: after.planningRecords) == releasedActivity)
        }
    }

    @Test func additiveActivitySchemaSharesTheExistingCloudFieldWithoutWeakeningVersionChecks() throws {
        let event = CompletionTestData.event()
        let change = MovieNightEventChange(baseline: event, scheduling: .establish,
            requestedAt: event.updatedAt)
        let result = try change.apply(to: event, actorID: event.proposerUserId)
        var activity = sampleActivity(event: result, id: change.operationID)
        activity.editPayload = try MovieNightPlanningPayload(MovieNightSchedulingActivity(change: change, result: result))
        let record = CKRecord(recordType: "MovieNightActivity")
        try MovieNightEditActivityCloudField.write(activity.editPayload, to: record)
        #expect(MovieNightEditActivityCloudField.read(record) == activity.editPayload)
        let payload = try #require(activity.editPayload)
        #expect(throws: MovieNightPlanningError.unreadable) {
            try payload.decode(MovieNightSchedulingActivity.self, keys: MovieNightSchedulingActivity.keys)
        }
        let roundtrip = try JSONDecoder().decode(MovieNightActivityEvent.self, from: JSONEncoder().encode(activity))
        #expect(roundtrip == activity)
        #expect(roundtrip.schedulingDetails?.operationID == change.operationID)
        activity.id = UUID()
        #expect(activity.schedulingDetails == nil)
        #expect(activity.editSummary()?.contains("nicht lesbar") == true)
    }

    @Test func futureSchedulingActivityStaysOpaqueAndLegacyEditingStillDecodes() throws {
        let event = CompletionTestData.event()
        var activity = sampleActivity(event: event, id: UUID())
        let future = MovieNightPlanningPayload(cloudString: " {\"schemaVersion\":3,\"action\":\"future\"} ")
        activity.editPayload = future
        let restored = try JSONDecoder().decode(MovieNightActivityEvent.self, from: JSONEncoder().encode(activity))
        #expect(restored.editPayload == future)
        #expect(restored.schedulingDetails == nil)
        #expect(restored.editVerb == "hat den Filmabend aktualisiert")
        let edit = MovieNightEventChange(baseline: event, note: .set("Neue Notiz"), requestedAt: event.updatedAt)
        let changed = try edit.apply(to: event, actorID: event.proposerUserId)
        activity.editPayload = try MovieNightPlanningPayload(MovieNightEditActivity(change: edit, result: changed))
        #expect(activity.editDetails?.changedNote == true)
        #expect(activity.schedulingDetails == nil)
        #expect(activity.editVerb == "hat die Notiz geändert")
    }

    @Test func unknownSchedulingCannotBeDeletedOrHiddenByPendingRecovery() async throws {
        try await withMovieNightEditFixture { f in
            var unknown = try f.currentPlanningEvent()
            let future = MovieNightPlanningPayload(cloudString: " {\"schemaVersion\":99,\"future\":true} ")
            unknown.schedulingPayload = future
            try await f.seedEditEvent(unknown)
            f.nights.deleteEvent(groupId: f.group, eventId: unknown.id,
                actorUserId: f.member.id, actorName: f.member.name)
            let retained = try f.currentPlanningEvent()
            #expect(retained == unknown)
            #expect(f.nights.editingIssue(for: unknown, actorID: f.member.id) != nil)
        }
        try await withMovieNightEditFixture(cloudQueues: true) { f in
            let initial = try f.currentPlanningEvent()
            let establish = MovieNightEventChange(baseline: initial, scheduling: .establish,
                requestedAt: f.control.instant)
            _ = await f.nights.establish(establish, authority: f.planningAuthority())
            var remote = try f.currentPlanningEvent()
            let future = MovieNightPlanningPayload(cloudString: " {\"schemaVersion\":99,\"future\":true} ")
            remote.schedulingPayload = future
            f.nights.eventsByGroup[f.group] = [remote]
            f.nights.overlayPendingPlanning(groupID: f.group)
            let retained = try f.currentPlanningEvent()
            #expect(retained == remote)
            #expect(f.nights.planningRecords.count == 1)
            let key = MovieNightEventQueueKey(groupId: f.group, eventId: remote.id)
            #expect(f.nights.planningIssuesByEvent[key] != nil)
        }
    }

    private func activity(for id: UUID, in records: [MovieNightPlanningRecord]) -> MovieNightActivityEvent? {
        for record in records where record.id == id { return record.activity }
        return nil
    }

    private func sampleActivity(event: MovieNightEvent, id: UUID) -> MovieNightActivityEvent {
        MovieNightActivityEvent(id: id, groupId: event.groupId, kind: .statusChanged,
            createdAt: event.updatedAt, eventId: event.id, eventStart: event.proposedStart,
            actorUserId: event.proposerUserId, actorName: event.proposerName,
            decision: nil, newStatus: event.status, note: nil)
    }
}
