import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollBackfillPersistenceTests {
    @Test func markerNeedsConfirmedWholeReadAndSurvivesOrdinaryOldSnapshots() async throws {
        let resources = DataSafetyResources(component: "poll-backfill-confirmation")
        defer { try? resources.dispose() }
        let files = CompletionWorkflowFaultAccess()
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL, fileAccess: files.nightAccess)
        let poll = try PollSyncTestSupport.poll(group: "upgrade", actor: UUID())
        var incoming = MovieNightLocalPersistence.Snapshot.empty()
        incoming.pollsByGroup["upgrade"] = [poll]
        incoming.pollBackfillVersions["route"] = 1
        try await local.commitSnapshot(incoming)
        let ordinary = try await local.loadConfirmed()
        #expect(ordinary.pollBackfillVersions.isEmpty)
        files.failWrite("movieNights.json")
        await #expect(throws: CompletionWorkflowFaultAccess.Fault.write) {
            _ = try await local.commitPollRead(incoming, backfillKey: "route", permit: MovieNightCompletionPermit())
        }
        let afterFailure = try await local.loadConfirmed()
        #expect(afterFailure.pollBackfillVersions.isEmpty)
        let confirmed = try await local.commitPollRead(incoming, backfillKey: "route", permit: MovieNightCompletionPermit())
        #expect(confirmed.pollBackfillVersions["route"] == 1)
        try await local.commitSnapshot(ordinary)
        let restarted = try await MovieNightLocalPersistence(baseDirectory: resources.rootURL).loadConfirmed()
        #expect(restarted.pollBackfillVersions["route"] == 1)
        #expect(restarted.pollsByGroup["upgrade"] == [poll])
    }

    @Test func lateBackfillAfterActivationRoundTripCannotCommitMarkerOrRows() async throws {
        let resources = DataSafetyResources(component: "poll-backfill-late")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        var incoming = MovieNightLocalPersistence.Snapshot.empty()
        incoming.pollsByGroup["A"] = [try PollSyncTestSupport.poll(group: "A", actor: UUID())]
        let original = MovieNightCompletionPermit()
        original.invalidate()
        await #expect(throws: MovieNightCompletionError.superseded) {
            _ = try await local.commitPollRead(incoming, backfillKey: "A.route", permit: original)
        }
        let saved = try await local.loadConfirmed()
        #expect(saved.pollBackfillVersions.isEmpty)
        #expect(saved.pollsByGroup.isEmpty)
    }
}
