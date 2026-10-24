import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightEditActivityTests {
    @Test func detailedActivitySurvivesRealSnapshotJournalAndRestartWithoutDuplication() async throws {
        try await withMovieNightEditFixture(cloudQueues: true) { f in
            let form = try f.editForm()
            form.edit { $0.start = f.event.proposedStart.addingTimeInterval(3_600); $0.note = "Neu" }
            _ = await form.save()
            let command = try #require(form.submission)
            let id = command.operationID
            let disk = try await f.local.loadConfirmed()
            let persistedActivities = MovieNightEditActivityTestLookup.activities(for: id,
                in: disk.activityByGroup[f.group] ?? [])
            let activity = try #require(persistedActivities.first)
            #expect(activity.editDetails?.changedNote == true)
            let entries = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let queuedRecord = try #require(MovieNightEditActivityTestLookup.planningRecord(for: id,
                groupID: f.group, eventID: f.event.id, in: entries))
            let expectedCommand = MovieNightPlanningCommand.change(command)
            #expect(queuedRecord.command == expectedCommand)
            #expect(queuedRecord.actorID == f.member.id)
            #expect(queuedRecord.cloudPending)
            let standaloneActivity = MovieNightEditActivityTestLookup.journalActivity(for: id, in: entries)
            #expect(standaloneActivity == nil)
            let queuedActivity = try #require(queuedRecord.activity)
            #expect(queuedActivity == activity)
            #expect(queuedActivity.editPayload == activity.editPayload)
            await f.restart()
            let restartedEntries = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let restartedRecord = try #require(MovieNightEditActivityTestLookup.planningRecord(for: id,
                groupID: f.group, eventID: f.event.id, in: restartedEntries))
            #expect(restartedRecord == queuedRecord)
            let loaded = MovieNightEditActivityTestLookup.activities(for: id,
                in: f.nights.activityEvents(for: f.group))
            let expectedActivities: [MovieNightActivityEvent] = [activity]
            #expect(loaded == expectedActivities)
            let result = await f.nights.apply(command, authority: f.planningAuthority())
            let expected: MovieNightPlanningOutcome = .acceptedPendingSync(id)
            #expect(result == expected)
            let retriedEntries = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let retriedRecord = try #require(MovieNightEditActivityTestLookup.planningRecord(for: id,
                groupID: f.group, eventID: f.event.id, in: retriedEntries))
            #expect(retriedRecord == queuedRecord)
            let afterRetry = MovieNightEditActivityTestLookup.activities(for: id,
                in: f.nights.activityEvents(for: f.group))
            #expect(afterRetry.count == 1)
        }
    }

    @Test(arguments: ["null", "17", "{\"future\":[1,2]}", "\"{\\\"schemaVersion\\\":99,\\\"future\\\":true}\""])
    func unknownOrWronglyTypedActivityPayloadIsPreservedAndRenderedGenerically(raw: String) throws {
        let activity = sampleActivity()
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(activity)) as? [String: Any])
        object["editPayload"] = try JSONSerialization.jsonObject(with: Data(raw.utf8), options: .fragmentsAllowed)
        let data = try JSONSerialization.data(withJSONObject: object, options: .sortedKeys)
        let decoded = try JSONDecoder().decode(MovieNightActivityEvent.self, from: data)
        #expect(decoded.editPayload != nil && decoded.editDetails == nil)
        #expect(decoded.editVerb == "hat den Filmabend aktualisiert")
        #expect(decoded.editSummary()?.contains("nicht lesbar") == true)
        let roundtrip = try JSONDecoder().decode(MovieNightActivityEvent.self, from: JSONEncoder().encode(decoded))
        #expect(roundtrip == decoded)
    }

    @Test func legacyActivityAndOptionalCloudStringAreCompatibleWithoutAContainer() throws {
        var activity = sampleActivity()
        let legacy = try JSONDecoder().decode(MovieNightActivityEvent.self, from: JSONEncoder().encode(activity))
        #expect(legacy.editPayload == nil && legacy.titleText == "Filmabend aktualisiert")
        let event = CompletionTestData.event(id: activity.eventId)
        let change = MovieNightEventChange(baseline: event, note: .set("Notiz"))
        let next = try change.apply(to: event, actorID: event.proposerUserId)
        activity.eventStart = next.proposedStart
        activity.editPayload = try MovieNightPlanningPayload(MovieNightEditActivity(change: change, result: next))
        let record = CKRecord(recordType: "MovieNightActivity")
        try MovieNightEditActivityCloudField.write(activity.editPayload, to: record)
        #expect(MovieNightEditActivityCloudField.read(record) == activity.editPayload)
        let future = MovieNightPlanningPayload(cloudString: " {\"schemaVersion\":99,\"future\":true} ")
        try MovieNightEditActivityCloudField.write(future, to: record)
        #expect(MovieNightEditActivityCloudField.read(record) == future)
        let opaque = MovieNightPlanningPayload(quarantinedJSON: .null)
        #expect(throws: MovieNightPlanningError.unreadable) { try MovieNightEditActivityCloudField.write(opaque, to: record) }
        #expect(MovieNightEditActivityCloudField.read(record) == future)
        #expect(activity.editSummary()?.contains("bleiben bestehen") == true)
    }

    private func sampleActivity() -> MovieNightActivityEvent {
        let event = CompletionTestData.event()
        return MovieNightActivityEvent(groupId: event.groupId, kind: .statusChanged,
            createdAt: event.updatedAt, eventId: event.id, eventStart: event.proposedStart,
            actorUserId: event.proposerUserId, actorName: event.proposerName,
            decision: nil, newStatus: nil, note: nil)
    }
}
