import Foundation
import Testing
@testable import filmfreaks

extension MovieFeedbackLifecycleTests {
    @Test func unreadableFencePreventsWritesUntilAPositiveRetry() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await seed(rig, store)
        let url = rig.disk.archive.url(for: context.scope)
        let original = try Data(contentsOf: url)
        rig.files.arm(.failControlRead)
        let attempt = await store.hide(movieID: 901, context: context)
        #expect(attempt == nil)
        #expect(store.state.error == .unavailable)
        #expect(store.entries.map(\.movieID) == [801])
        let kept = try Data(contentsOf: url)
        #expect(kept == original)
        await store.retry(context: context)
        #expect(store.entries.map(\.movieID) == [801, 901])
        #expect(store.state.error == nil)
    }

    @Test func confirmedEndWithMissingReadbackCanStillBeCleanedExactlyOnce() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let (groups, lifecycle) = await bind(rig)
        let original = try await seed(rig, lifecycle.store)
        try await groups.performGroupRemoval(groupID: group, ticket: groups.discoveryTicket) {
            rig.files.arm(.failControlReadback)
        }
        #expect(lifecycle.hasFailure)
        let stored = try await rig.disk.phase(group)
        #expect(stored == .ended)
        let done = await lifecycle.authorizeCleanup(groupID: group)
        #expect(done)
        #expect(!lifecycle.hasFailure)
        var completions = 0
        try await groups.performGroupRemoval(groupID: group, ticket: groups.discoveryTicket) {
            completions += 1
        }
        #expect(completions == 1)
        #expect(lifecycle.pending.isEmpty)
        try await expectBlocked(rig.disk, scope: original.scope)
        let key = MovieFeedbackArchive.groupKey(group)
        let marker = rig.disk.archive.controlDirectory.appendingPathComponent(key + ".json")
        let bytes = try Data(contentsOf: marker)
        let parsed = try JSONSerialization.jsonObject(with: bytes)
        let record = try #require(parsed as? [String: Any])
        #expect(Set(record.keys) == ["version", "groupKey", "phase"])
        #expect(record["groupKey"] as? String == key)
        #expect(record["phase"] as? String == "removed")
    }

    @Test func releaseErrorAfterActualRemovalDoesNotLockTheProfile() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let (groups, lifecycle) = await bind(rig)
        let context = try await seed(rig, lifecycle.store)
        do {
            try await groups.performGroupRemoval(groupID: group, ticket: groups.discoveryTicket) {
                rig.files.arm(.failAfterRemoval)
                throw GroupDiscoveryTestFixtures.denied
            }
            Issue.record("An unsuccessful group action was accepted")
        } catch let error as GroupDiscoveryFailure {
            #expect(error.kind == .permissionDenied)
        }
        let restored = try await rig.loadedContext(lifecycle.store)
        #expect(restored.scope == context.scope)
        #expect(lifecycle.store.entries.map(\.movieID) == [801])
        #expect(!lifecycle.hasFailure)
        #expect(lifecycle.pending.isEmpty)
    }

    @Test func damagedMarkerIsNeverAuthorizationForAnotherGroup() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let (groups, lifecycle) = await bind(rig)
        let original = try await seed(rig, lifecycle.store)
        try await groups.performGroupRemoval(groupID: group, ticket: groups.discoveryTicket) {}
        let control = rig.disk.archive.controlDirectory
        let first = control.appendingPathComponent(MovieFeedbackArchive.groupKey(group) + ".json")
        let other = control.appendingPathComponent(MovieFeedbackArchive.groupKey("nebenan") + ".json")
        let bytes = try Data(contentsOf: first)
        try rig.files.writeDataAtomically(bytes, to: other)
        await lifecycle.recover()
        #expect(lifecycle.hasFailure)
        #expect(lifecycle.pending["nebenan"] == nil)
        let finished = await lifecycle.authorizeCleanup(groupID: group)
        #expect(finished)
        #expect(lifecycle.hasFailure)
        let kept = try Data(contentsOf: other)
        #expect(kept == bytes)
        try await expectBlocked(rig.disk, scope: original.scope)
        try FileManager.default.removeItem(at: other)
        await lifecycle.recover()
        #expect(!lifecycle.hasFailure)
    }
}
