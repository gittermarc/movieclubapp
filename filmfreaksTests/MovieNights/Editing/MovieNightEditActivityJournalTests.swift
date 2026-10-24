import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightEditActivityJournalTests {
    @Test func oldACKKeepsBothNestedActivitiesAcrossRestartAndAnIdempotentEditorRetry() async throws {
        try await withMovieNightEditFixture(cloudQueues: true) { f in
            let firstForm = try f.editForm()
            firstForm.edit { $0.note = "Erste Änderung" }
            let firstResult = await firstForm.save()
            let first = try #require(firstForm.submission)
            let expectedFirst: MovieNightPlanningOutcome? = .acceptedPendingSync(first.operationID)
            #expect(firstResult == expectedFirst)
            let firstEntries = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let firstEntry = try #require(MovieNightEditActivityTestLookup.eventEntry(for: f.event.id,
                groupID: f.group, in: firstEntries))
            let firstRecord = try #require(MovieNightEditActivityTestLookup.planningRecord(for: first.operationID,
                groupID: f.group, eventID: f.event.id, in: firstEntries))
            let firstActivity = try #require(firstRecord.activity)

            let secondForm = try f.editForm()
            secondForm.edit { $0.start = f.event.proposedStart.addingTimeInterval(3_600); $0.note = "Zweite Änderung" }
            let secondResult = await secondForm.save()
            let second = try #require(secondForm.submission)
            let expectedSecond: MovieNightPlanningOutcome? = .acceptedPendingSync(second.operationID)
            #expect(secondResult == expectedSecond)
            let secondEntries = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let secondEntry = try #require(MovieNightEditActivityTestLookup.eventEntry(for: f.event.id,
                groupID: f.group, in: secondEntries))
            let secondRecord = try #require(MovieNightEditActivityTestLookup.planningRecord(for: second.operationID,
                groupID: f.group, eventID: f.event.id, in: secondEntries))
            let secondActivity = try #require(secondRecord.activity)
            #expect(firstEntry.token != secondEntry.token)
            #expect(secondEntry.planningRecords?.count == 2)
            #expect(secondEntry.activity == nil)
            #expect(firstRecord.actorID == f.member.id && secondRecord.actorID == f.member.id)
            #expect(firstRecord.cloudPending && secondRecord.cloudPending)

            try f.nightJournal.removeConfirmed(recordType: .event, recordId: f.event.id.uuidString,
                matchingToken: firstEntry.token, groupId: f.group)
            let afterOldACK = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(afterOldACK == secondEntries)
            let wrongGroup = MovieNightEditActivityTestLookup.planningRecord(for: second.operationID,
                groupID: "anderer-club", eventID: f.event.id, in: afterOldACK)
            let wrongEvent = MovieNightEditActivityTestLookup.planningRecord(for: second.operationID,
                groupID: f.group, eventID: UUID(), in: afterOldACK)
            #expect(wrongGroup == nil && wrongEvent == nil)

            await f.restart()
            let restartedEntries = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let restartedFirst = try #require(MovieNightEditActivityTestLookup.planningRecord(for: first.operationID,
                groupID: f.group, eventID: f.event.id, in: restartedEntries))
            let restartedSecond = try #require(MovieNightEditActivityTestLookup.planningRecord(for: second.operationID,
                groupID: f.group, eventID: f.event.id, in: restartedEntries))
            #expect(restartedFirst == firstRecord)
            #expect(restartedSecond == secondRecord)
            let retry = await f.nights.apply(second, authority: f.planningAuthority())
            let expectedRetry: MovieNightPlanningOutcome = .acceptedPendingSync(second.operationID)
            #expect(retry == expectedRetry)
            let retriedEntries = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let retriedFirst = try #require(MovieNightEditActivityTestLookup.planningRecord(for: first.operationID,
                groupID: f.group, eventID: f.event.id, in: retriedEntries))
            let retriedSecond = try #require(MovieNightEditActivityTestLookup.planningRecord(for: second.operationID,
                groupID: f.group, eventID: f.event.id, in: retriedEntries))
            #expect(retriedFirst == firstRecord)
            #expect(retriedSecond == secondRecord)
            let firstActivities = MovieNightEditActivityTestLookup.activities(for: first.operationID,
                in: f.nights.activityEvents(for: f.group))
            let secondActivities = MovieNightEditActivityTestLookup.activities(for: second.operationID,
                in: f.nights.activityEvents(for: f.group))
            let expectedFirstActivities: [MovieNightActivityEvent] = [firstActivity]
            let expectedSecondActivities: [MovieNightActivityEvent] = [secondActivity]
            #expect(firstActivities == expectedFirstActivities)
            #expect(secondActivities == expectedSecondActivities)
        }
    }
}
