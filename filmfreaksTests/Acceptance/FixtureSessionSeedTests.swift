import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FixtureSessionSeedTests {
    @Test func completedSeedNeverRepopulatesEmptyCollectionsAfterNewPersistenceOwner() throws {
        let resources = DataSafetyResources(component: "acceptance-seed-restart")
        defer { try? resources.dispose() }
        let group = "acceptance-seed-group"
        let member = User(name: "Lokales Mitglied")
        var watched = Movie(title: "Gesehen", year: "2025")
        watched.groupId = group
        var backlog = Movie(title: "Backlog", year: "2026")
        backlog.groupId = group
        try AppShellUITestCollectionSeed.prepare(root: resources.rootURL, persistence: resources.persistence,
            groups: [group], movies: { _ in [watched] }, backlog: { _ in [backlog] }, members: [member])
        try resources.persistence.saveMoviesImmediately([], groupId: group)
        try resources.persistence.saveBacklogMoviesImmediately([], groupId: group)
        resources.persistence.saveUsers([], groupId: group)
        resources.persistence.flushPendingWritesForTesting()
        let reloaded = PersistenceManager(baseDir: resources.rootURL, userDefaults: resources.defaults)
        var seedCalls = 0
        try AppShellUITestCollectionSeed.prepare(root: resources.rootURL, persistence: reloaded,
            groups: [group], movies: { _ in seedCalls += 1; return [watched] },
            backlog: { _ in seedCalls += 1; return [backlog] }, members: [member])
        #expect(seedCalls == 0)
        #expect(try reloaded.loadMoviesStrict(groupId: group).isEmpty)
        #expect(try reloaded.loadBacklogMoviesStrict(groupId: group).isEmpty)
        #expect(reloaded.loadUsers(groupId: group).isEmpty)
        #expect(try AppShellUITestSessionSeed.isPrepared("shell-collections-v1", root: resources.rootURL))
    }

    @Test func incompletePreparationBlocksReseedingAndPreservesItsFiles() throws {
        let resources = DataSafetyResources(component: "acceptance-seed-interrupted")
        defer { try? resources.dispose() }
        let name = "shell-collections-v1"
        try AppShellUITestSessionSeed.begin(name, root: resources.rootURL)
        let marker = resources.rootURL.appendingPathComponent("fixtureSeeds/" + name + ".json")
        let before = try Data(contentsOf: marker)
        var calls = 0
        #expect(throws: (any Error).self) {
            try AppShellUITestCollectionSeed.prepare(root: resources.rootURL, persistence: resources.persistence,
                groups: ["isolated"], movies: { _ in calls += 1; return [] }, backlog: { _ in [] }, members: [])
        }
        #expect(calls == 0)
        #expect(try Data(contentsOf: marker) == before)
    }

    @Test func unreadableMarkerDoesNotAuthorizeOverwritingSavedData() throws {
        let resources = DataSafetyResources(component: "acceptance-seed-corrupt")
        defer { try? resources.dispose() }
        let name = "shell-collections-v1"
        try AppShellUITestSessionSeed.complete(name, root: resources.rootURL)
        let marker = resources.rootURL.appendingPathComponent("fixtureSeeds/" + name + ".json")
        let bytes = Data("{\"version\":999,\"preserved\":true}".utf8)
        try bytes.write(to: marker, options: .atomic)
        #expect(throws: (any Error).self) {
            try AppShellUITestCollectionSeed.prepare(root: resources.rootURL, persistence: resources.persistence,
                groups: ["isolated"], movies: { _ in [] }, backlog: { _ in [] }, members: [])
        }
        #expect(try Data(contentsOf: marker) == bytes)
    }
}
