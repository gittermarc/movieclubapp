import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollFinalizationJournalTests {
    @Test func eventAndDecisionActivityEnterTheExistingJournalAtOneVerifiedBoundary() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
            _ = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
            let applied = try await f.local.commitFinalizationEvent(plan, cloudPending: false,
                permit: MovieNightCompletionPermit())
            let activity = try #require(applied.snapshot.activityByGroup[f.group]?.first {
                $0.id == plan.operationID
            })
            let token = UUID()
            f.files.failWrite(MovieNightCloudDirtyJournal.fileName)
            #expect(throws: CompletionWorkflowFaultAccess.Fault.write) {
                _ = try f.nightJournal.recordFinalization(plan, token: token, activity: activity)
            }
            let noPartialWrite = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(noPartialWrite.isEmpty)
            f.files.failWrite(MovieNightCloudDirtyJournal.fileName, readBack: true)
            #expect(throws: CompletionWorkflowFaultAccess.Fault.readBack) {
                _ = try f.nightJournal.recordFinalization(plan, token: token, activity: activity)
            }
            let restarted = MovieNightCloudDirtyJournal(rootURL: f.resources.rootURL,
                fileAccess: f.files.nightAccess)
            _ = try restarted.recordFinalization(plan, token: token, activity: activity)
            let rows = try restarted.entriesConfirmed(groupId: f.group)
            #expect(rows.count == 2)
            #expect(rows.first { $0.recordType == .event }?.finalizationPlan == plan)
            #expect(rows.first { $0.recordType == .activity }?.activity == activity)
            #expect(rows.allSatisfy { $0.token == token && $0.groupId == f.group })
            _ = try restarted.recordFinalization(plan, token: token, activity: activity)
            let repeated = try restarted.entriesConfirmed(groupId: f.group)
            #expect(repeated == rows)
        }
    }
}
