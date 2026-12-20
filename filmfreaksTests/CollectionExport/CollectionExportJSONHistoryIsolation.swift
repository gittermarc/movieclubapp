#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

extension CollectionExportJSONHistoryTests {
    @Test func JSONUsesThePublicationAndLeavesStoresAndIsolatedCachesUntouched() async throws {
        let rig = try CollectionExportTestStores()
        defer { try? rig.resources.dispose() }
        let discovery = await rig.groups.refresh()
        typealias History = YearInReviewHistory
        let backlog = CollectionExportHistory.backlog
        rig.publish(watched: History.watched, backlog: backlog, members: History.members)
        rig.users.selectedUser = History.a

        // Intentionally different persisted inputs expose both rereads and write-backs.
        let cache = rig.resources.persistence
        let group = History.group
        try cache.saveMoviesImmediately([], groupId: group)
        try cache.saveBacklogMoviesImmediately([], groupId: group)
        cache.saveUsers([], groupId: group)
        cache.flushPendingWritesForTesting()
        let files = [
            cache.fileURLForTesting(kind: .watchedMovies, groupId: group),
            cache.fileURLForTesting(kind: .backlogMovies, groupId: group),
            cache.fileURLForTesting(kind: .users, groupId: group)
        ]
        let original = try files.map { try Data(contentsOf: $0) }
        let defaults = rig.resources.defaults
        let suite = rig.resources.suiteName
        let settings = NSDictionary(dictionary: defaults.persistentDomain(forName: suite) ?? [:])

        let source = try rig.capture().get()
        let inventory = try await source.validated()
        try #require(rig.current(source))
        let options = CollectionExportOptions(ratings: .all, backlogDecision: .include)
        let time = try CollectionExportProjectionFixture.time()
        let projection = try await CollectionExportProjector.project(inventory, options: options, time: time)
        try #require(rig.current(source))
        let file = try await CollectionExportJSON.encode(projection.document)
        try #require(rig.current(source))
        let decoded = try CollectionExportJSONReader.read(file.data)
        #expect(decoded.films.count == 12)
        #expect(decoded.films.flatMap(\.ratings).count == 20)
        #expect(decoded.films.flatMap(\.ratings).compactMap(\.profileKey).count == 19)
        #expect(rig.movies.movies == History.watched)
        #expect(rig.movies.backlogMovies == backlog)
        #expect(rig.users.users == History.members)
        #expect(rig.users.selectedUser == History.a)
        #expect(rig.groups.discovery == discovery)
        cache.flushPendingWritesForTesting()
        let current = try files.map { try Data(contentsOf: $0) }
        let currentSettings = NSDictionary(dictionary: defaults.persistentDomain(forName: suite) ?? [:])
        let cacheUnchanged = current == original
        let defaultsUnchanged = settings == currentSettings
        #expect(cacheUnchanged)
        #expect(defaultsUnchanged)
    }
}
#endif
