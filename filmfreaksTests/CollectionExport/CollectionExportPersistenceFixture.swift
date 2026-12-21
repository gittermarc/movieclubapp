#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Setup, writes and restarts are completed before entering a read-only interval.
@MainActor
final class CollectionExportPersistenceFixture {
    let f: AcceptanceJourneyFixture
    let source: AcceptanceJourneyDiscovery
    let reader: GroupDiscoveryTestReader
    let groups: CloudKitGroupStore
    let transport = RatingCoordinatorTestTransport()
    private(set) var drafts: RatingDraftStore
    let key: RatingDraftKey

    private init(_ f: AcceptanceJourneyFixture, source: AcceptanceJourneyDiscovery) {
        self.f = f
        self.source = source
        let reader = GroupDiscoveryTestReader()
        reader.add(GroupDiscoveryTestFixtures.context(id: f.group))
        self.reader = reader
        groups = CloudKitGroupStore(reader: reader, defaults: f.resources.defaults,
                                    notificationCenter: NotificationCenter())
        key = RatingDraftKey(groupId: f.group, movieId: f.watched.id, reviewerId: f.member.id)
        drafts = RatingDraftStore(rootURL: f.resources.rootURL, timing: source.ratingClock, debounce: 600)
    }

    static func run(
        _ body: @MainActor (CollectionExportPersistenceFixture) async throws -> Void
    ) async throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let source = AcceptanceJourneyDiscovery()
        let f = try AcceptanceJourneyFixture(cloudQueues: true, discovery: source)
        let rig = CollectionExportPersistenceFixture(f, source: source)
        do {
            try await rig.prepareStores()
            try await body(rig)
        } catch {
            await f.cleanup()
            throw error
        }
        await f.cleanup()
    }

    private func prepareStores() async throws {
        await f.ready()
        await groups.refresh()
        installOfflineRatingQueue()
        let queue = try #require(f.movies.cloudSyncCoordinator)
        try queue.queueChanges(saves: [(f.backlog, true)], deleteIDs: [])
        _ = try await f.makePlannedEvent()
        f.persistence.flushPendingWritesForTesting()
        try checkQueues()
        let absent = try await drafts.load(key: key) == nil
        try #require(absent, "Entwurf vor der ersten Änderung")
    }

    private func installOfflineRatingQueue() {
        f.movies.configureRatingSync(transport: transport)
        f.movies.restoreAllPendingRatings()
    }

    private func checkQueues() throws {
        let queue = try #require(f.movies.cloudSyncCoordinator)
        let nights = try #require(f.nights.cloudSyncCoordinator)
        let movieQueued = queue.pendingTokensForTesting(groupId: f.group)[f.backlog.id] != nil
        let eventQueued = !nights.pendingEventSaves.isEmpty
        try #require(movieQueued, "Filmwarteschlange")
        try #require(eventQueued, "Filmabendwarteschlange")
        try #require(!f.movieTransport.online && !f.nightProbe.online)
    }

    func checkpoint(over row: Rating) async throws -> RatingDraft {
        let draft = RatingDraft(key: key, content: .init(fazitScore: 2, comment: "Nicht abgegeben"),
                                updatedAt: f.now.addingTimeInterval(1), baseline: row)
        try drafts.stage(draft)
        try await drafts.flush(key: key)
        let disk = RatingDraftStore(rootURL: f.resources.rootURL, timing: source.ratingClock, debounce: 600)
        let persisted = try await disk.load(key: key) == draft
        try #require(persisted, "Neuer Entwurf")
        return draft
    }

    func restart(with draft: RatingDraft) async throws {
        let activation = f.movies.ratingWriteContext
        await f.restart()
        installOfflineRatingQueue()
        await f.nights.flushPendingPersistence()
        f.persistence.flushPendingWritesForTesting()
        drafts = RatingDraftStore(rootURL: f.resources.rootURL, timing: source.ratingClock, debounce: 600)
        let restored = try await drafts.load(key: key) == draft
        try #require(restored, "Entwurf nach Neustart")
        let changed = f.movies.ratingWriteContext != activation
        try #require(changed, "Neue Aktivierung")
        try checkQueues()
    }
}
#endif
