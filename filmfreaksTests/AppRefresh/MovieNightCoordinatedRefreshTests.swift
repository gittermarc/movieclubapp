import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCoordinatedRefreshTests {
    @Test func typedWaitersShareTheActualCompletionAndFailure() async throws {
        let resources = DataSafetyResources(component: "night-read-join")
        let reader = MovieNightReadGate()
        defer { reader.releaseAll(); try? resources.dispose() }
        let store = MovieNightStore(
            useCloud: false, persistence: MovieNightLocalPersistence(baseDirectory: resources.rootURL),
            defaults: resources.defaults, cloudReader: reader
        )
        let context = domainTestContext("group-a")
        store.activate(context: context)
        let first = Task { await store.refreshFromCloudResult(context: context) }
        try await reader.entered.wait()
        let called = TestEventCounter()
        var returned = false
        let second = Task {
            called.increment()
            let result = await store.refreshFromCloudResult(context: context)
            returned = true
            return result
        }
        try await called.wait()
        #expect(!returned)
        reader.finish(.failure(DomainReadTestError.offline))
        let a = await first.value, b = await second.value
        #expect(a == b)
        if case .failed = a {} else { Issue.record("A failed read must report failure to both waiters.") }
        #expect(reader.snapshotRequests.count == 1)
        #expect(reader.maximumActive == 1)
        #expect(store.lastCloudSyncErrorByGroup["group-a"] != nil)
        await store.flushPendingPersistence()
    }

    @Test func uuidWithoutRoutingNeverCallsThePublicSnapshotReader() async throws {
        let resources = DataSafetyResources(component: "night-read-no-routing")
        let reader = MovieNightReadGate()
        defer { reader.releaseAll(); try? resources.dispose() }
        let store = MovieNightStore(
            useCloud: false, persistence: MovieNightLocalPersistence(baseDirectory: resources.rootURL),
            defaults: resources.defaults, cloudReader: reader
        )
        let context = domainTestContext(UUID().uuidString)
        store.activate(context: context)
        let result = await store.refreshFromCloudResult(context: context)
        if case .failed = result {} else { Issue.record("Missing routing must block the read.") }
        #expect(reader.snapshotRequests.isEmpty && reader.changesRequests.isEmpty)
        await store.flushPendingPersistence()
    }

    @Test func staleAccountResultCannotPublishSuccessAndNextReadStillRuns() async throws {
        let resources = DataSafetyResources(component: "night-read-account")
        let reader = MovieNightReadGate()
        defer { reader.releaseAll(); try? resources.dispose() }
        let store = MovieNightStore(
            useCloud: false, persistence: MovieNightLocalPersistence(baseDirectory: resources.rootURL),
            defaults: resources.defaults, cloudReader: reader
        )
        let context = domainTestContext("group-a")
        store.activate(context: context)
        let old = Task { await store.refreshFromCloudResult(context: context) }
        try await reader.entered.wait()
        store.invalidateRefreshSession()
        reader.finish(.success(.init(events: [], responses: [], activity: [], presets: [])))
        let oldResult = await old.value
        #expect(oldResult == .superseded)
        #expect(store.lastCloudSyncAtByGroup["group-a"] == nil)
        let retry = Task { await store.refreshFromCloudResult(context: context, force: false) }
        try await reader.entered.wait(for: 2)
        reader.finish(.success(.init(events: [], responses: [], activity: [], presets: [])), at: 1)
        let result = await retry.value
        #expect(result == .succeeded)
        #expect(store.lastCloudSyncAtByGroup["group-a"] != nil)
        #expect(reader.maximumActive == 1)
        reader.immediateSnapshot = .init(events: [], responses: [], activity: [], presets: [])
        let recent = await store.refreshFromCloudResult(context: context, force: false)
        #expect(recent == .succeeded)
        #expect(reader.snapshotRequests.count == 2)
        await store.flushPendingPersistence()
    }

    @Test func lateFailureIsIgnoredAfterAToBToA() async throws {
        let resources = DataSafetyResources(component: "night-read-aba")
        let reader = MovieNightReadGate()
        defer { reader.releaseAll(); try? resources.dispose() }
        let store = MovieNightStore(
            useCloud: false, persistence: MovieNightLocalPersistence(baseDirectory: resources.rootURL),
            defaults: resources.defaults, cloudReader: reader
        )
        let oldContext = domainTestContext("group-a")
        store.activate(context: oldContext)
        let old = Task { await store.refreshFromCloudResult(context: oldContext) }
        try await reader.entered.wait()
        store.activate(context: domainTestContext("group-b"))
        store.activate(context: domainTestContext("group-a"))
        reader.finish(.failure(DomainReadTestError.offline))
        let result = await old.value
        #expect(result == .superseded)
        #expect(store.lastCloudSyncErrorByGroup["group-a"] == nil)
        await store.flushPendingPersistence()
    }
}
