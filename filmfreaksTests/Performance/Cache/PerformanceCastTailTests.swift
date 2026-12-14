#if DEBUG
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct PerformanceCastTailTests {
    @Test(arguments: [false, true])
    func heldStartupCreditsOnlyReplaceEligibleBacklogCastAfterSuccess(fails: Bool) async throws {
        let session = DataSafetyResources(component: "performance-credits")
        defer { try? session.dispose() }
        let group = "performance-group"
        session.defaults.set(group, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        try PerformanceCollection.prepare(count: 100, groupID: group, resources: session)
        try await PerformanceCaches(root: session.rootURL).prepare(disk: false)
        let caches = PerformanceCaches(root: session.rootURL)
        let probe = PerformanceCastTail(caches: caches, fails: fails)
        let store = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: session.persistence, defaults: session.defaults, networkIsAvailable: { false },
            automaticallyStartCloudSync: false, optionalMetadataService: probe.makeService(),
            optionalMetadataSeedSink: { _, _ in }))
        defer { store.invalidateOptionalMovieMetadata() }
        let watched = store.movies
        let backlog = store.backlogMovies
        try await dataSafetyEventually("Die Startanreicherung hat die drei Worker nicht belegt.") {
            probe.pendingCount == 3
        }
        #expect(store.backlogMovies == backlog)
        #expect(backlog.filter { $0.cast?.first?.personId == -1 }.count == 4)
        let metrics = try await probe.finish(store: store)
        #expect(metrics["castCalls"] == 4)
        #expect(metrics["castUpdated"] == (fails ? 0 : 4))
        #expect(store.movies == watched)
        for index in backlog.indices {
            if !fails && index.isMultiple(of: 5) {
                #expect(store.backlogMovies[index].cast?.count == 8)
                #expect(store.backlogMovies[index].cast?.first?.personId == 8_300_000)
            } else {
                #expect(store.backlogMovies[index] == backlog[index])
            }
        }
        session.persistence.flushPendingWritesForTesting()
        let saved = try session.persistence.loadBacklogMoviesStrict(groupId: group)
        #expect(saved == store.backlogMovies)
        let sourceCalls = await caches.source.metadataSourceCalls
        #expect(sourceCalls == 0)
    }

    @Test func missingStartupJobIsRejectedWithoutWaitingForAnUnreachableEndpoint() async throws {
        let session = DataSafetyResources(component: "performance-credits-disabled")
        defer { try? session.dispose() }
        let caches = PerformanceCaches(root: session.rootURL)
        let probe = PerformanceCastTail(caches: caches, fails: false)
        let store = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: session.persistence, defaults: session.defaults, automaticallyStartCloudSync: false,
            optionalMetadataService: probe.makeService(), automaticallyEnrichMovieMetadata: false))
        await #expect(throws: PerformanceCastTail.Failure.self) { try await probe.finish(store: store) }
    }
}
#endif
