import Foundation
@testable import filmfreaks

@MainActor
final class CompletionStoreFixture {
    let resources: DataSafetyResources
    let movies: MovieStore
    let users: UserStore
    let nights: MovieNightStore
    let local: MovieNightLocalPersistence
    let journal: MovieNightCloudDirtyJournal
    let transport = CompletionBatchTransport()
    let probe = CompletionSyncProbe()
    let member: User
    let namesake: User
    let event: MovieNightEvent

    init(journalAccess: MovieNightFileAccess = .local, cloudReader: (any MovieNightCloudReading)? = nil) throws {
        let resources = DataSafetyResources(component: "completion-stores")
        self.resources = resources
        let member = User(id: CompletionTestData.actor, name: "Gleicher Anzeigename")
        let namesake = User(id: UUID(), name: member.name)
        self.member = member
        self.namesake = namesake
        let group = CompletionTestData.group
        resources.defaults.set(group, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        var known = Movie(id: UUID(), title: "Bereits gesehen", year: "1995")
        known.groupId = group
        known.watchedDate = CompletionTestData.date.addingTimeInterval(-1_000_000)
        known.ratings = [Rating(reviewerId: member.id, reviewerName: member.name,
                                scores: [:], comment: "Bestehender reiner Textbeitrag")]
        var unknown = Movie(id: UUID(), title: "Ohne Datum", year: "2000")
        unknown.groupId = group
        var backlog = Movie(id: UUID(), title: "Sammlung", year: "2026")
        backlog.groupId = group
        for id in [group, "completion-other"] {
            try resources.persistence.saveMoviesImmediately([known, unknown], groupId: id)
            try resources.persistence.saveBacklogMoviesImmediately([backlog], groupId: id)
            resources.persistence.saveUsers([member, namesake], groupId: id)
        }
        resources.persistence.flushPendingWritesForTesting()
        movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false, automaticallyLoadInitialCloudData: false))
        users = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults)
        users.activate(context: movies.ratingWriteContext)
        users.selectedUser = member
        local = MovieNightLocalPersistence(baseDirectory: resources.rootURL.appendingPathComponent("nights"))
        journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL, fileAccess: journalAccess)
        nights = MovieNightStore(useCloud: false, persistence: local, defaults: resources.defaults, cloudReader: cloudReader)
        nights.activate(context: movies.ratingWriteContext)
        event = CompletionTestData.event()
        probe.online = false
        let nights = self.nights
        nights.cloudSyncCoordinator = probe.coordinator(transport: transport, journal: journal,
            onACK: { [weak nights] in nights?.acknowledgeCompletion($0) })
    }

    func prepare() async throws {
        await nights.initialLoadTask?.value
        nights.eventsByGroup[event.groupId] = [event]
        nights.persist()
        await nights.flushPendingPersistence()
        resources.persistence.flushPendingWritesForTesting()
    }

    func session() -> MovieNightCompletionSession {
        .init(movieStore: movies, userStore: users, movieNightStore: nights)
    }

    func activate(_ group: String?) {
        movies.activateGroup(id: group, name: group, refresh: false)
        users.activate(context: movies.ratingWriteContext)
        nights.activate(context: movies.ratingWriteContext)
    }

    func movieFileBytes() throws -> [String: Data] {
        resources.persistence.flushPendingWritesForTesting()
        var files: [String: Data] = [:]
        let directory = resources.rootURL.appendingPathComponent(GroupScopedStorage.groupsFolderName)
        let paths = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: [.isRegularFileKey])
        while let url = paths?.nextObject() as? URL {
            guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true,
                  !url.lastPathComponent.hasPrefix("movie_night_") else { continue }
            files[url.path] = try Data(contentsOf: url)
        }
        return files
    }

    func cleanup() async {
        nights.cloudSyncCoordinator?.cancelScheduledFlush()
        await nights.flushPendingPersistence()
        try? resources.dispose()
    }
}
