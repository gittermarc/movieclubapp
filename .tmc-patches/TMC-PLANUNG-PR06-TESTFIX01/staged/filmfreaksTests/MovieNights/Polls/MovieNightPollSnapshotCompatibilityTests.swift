import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollSnapshotCompatibilityTests {
    @Test func actualVersionOneThroughThreeDecodeWithoutPollMigrationWrites() async throws {
        let resources = DataSafetyResources(component: "poll-snapshot-legacy")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        try await local.commitSnapshot(CompletionTestData.snapshot([event]))
        let url = await local.fileURLForTesting()
        let source = try Data(contentsOf: url)
        let sourceJSON = try JSONSerialization.jsonObject(with: source)
        let object = try #require(sourceJSON as? [String: Any])
        for version in [1, 2, 3] {
            var legacy = object
            legacy["schemaVersion"] = version
            for key in ["pollsByGroup", "pollBallotsByGroup", "pollRecords", "pollBackfillVersions", "pollCloudOpaqueRecords", "pollRemovedKeys", "pollBallotRemovedKeys", "pollFinalizations"] {
                legacy.removeValue(forKey: key)
            }
            let bytes = try JSONSerialization.data(withJSONObject: legacy, options: [.sortedKeys])
            try bytes.write(to: url)
            let loaded = try await local.loadConfirmed()
            #expect(loaded.schemaVersion == version)
            #expect(loaded.eventsByGroup[event.groupId]?.first?.id == event.id)
            #expect(loaded.pollsByGroup.isEmpty)
            #expect(loaded.pollRecords.isEmpty)
            #expect(loaded.pollFinalizations.isEmpty)
            let afterRead = try Data(contentsOf: url)
            #expect(afterRead == bytes)
        }
        var future = object
        // PR 06 writes and accepts version 5. Version 6 remains unsupported.
        future["schemaVersion"] = 6
        let futureBytes = try JSONSerialization.data(withJSONObject: future, options: [.sortedKeys])
        try futureBytes.write(to: url)
        await #expect(throws: MovieNightCompletionError.unsupportedVersion) { _ = try await local.loadConfirmed() }
        let afterFutureRead = try Data(contentsOf: url)
        #expect(afterFutureRead == futureBytes)
        await #expect(throws: MovieNightCompletionError.unsupportedVersion) { try await local.commitSnapshot(.empty()) }
        let afterFuture = try Data(contentsOf: url)
        #expect(afterFuture == futureBytes)
    }

    @Test func malformedEnvelopeIsRetainedAndDoesNotHideOrBlockReadableNeighbour() async throws {
        let resources = DataSafetyResources(component: "poll-snapshot-quarantine")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let actor = UUID()
        let healthy = try PollSyncTestSupport.poll(group: "mixed", actor: actor)
        _ = try await PollPersistenceTestSupport.commit(PollSyncTestSupport.record(healthy), to: local)
        let url = await local.fileURLForTesting()
        let encoded = try Data(contentsOf: url)
        let encodedJSON = try JSONSerialization.jsonObject(with: encoded)
        var object = try #require(encodedJSON as? [String: Any])
        var groups = try #require(object["pollsByGroup"] as? [String: [[String: Any]]])
        let damagedID = UUID()
        let malformed: [String: Any] = ["id": damagedID.uuidString, "groupId": "mixed", "future": ["retained": true]]
        groups["mixed", default: []].append(malformed)
        object["pollsByGroup"] = groups
        try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]).write(to: url)
        let mixed = try await local.loadConfirmed()
        #expect(mixed.pollsByGroup["mixed"] == [healthy])
        #expect(mixed.pollIssues.count == 1)
        #expect(mixed.pollIssues[0].blocks(groupID: "mixed", pollID: damagedID))
        #expect(!mixed.pollIssues[0].blocks(groupID: "mixed", pollID: healthy.id))
        let edit = try PollSyncTestSupport.update(healthy)
        _ = try await PollPersistenceTestSupport.commit(edit, to: local)
        try await local.commitSnapshot(mixed)
        let saved = try await local.loadConfirmed()
        let expectedPoll = try #require(edit.poll)
        #expect(saved.pollIssues == mixed.pollIssues)
        #expect(saved.pollsByGroup["mixed"] == [expectedPoll])
        let savedBytes = try Data(contentsOf: url)
        let savedObject = try JSONSerialization.jsonObject(with: savedBytes)
        let savedJSON = try #require(savedObject as? [String: Any])
        let savedGroups = try #require(savedJSON["pollsByGroup"] as? [String: [[String: Any]]])
        var damagedRaw: [String: Any]?
        for row in savedGroups["mixed"] ?? [] where row["id"] as? String == damagedID.uuidString { damagedRaw = row }
        let raw = try #require(damagedRaw)
        #expect(raw["future"] as? [String: Bool] == ["retained": true])
    }
}
