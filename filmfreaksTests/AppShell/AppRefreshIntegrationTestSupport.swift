import Foundation
@testable import filmfreaks

/// The actual discovery store reads only these local values. Domain stages are
/// controlled by asynchronous gates, never by CloudKit or elapsed sleeps.
@MainActor
final class AppRefreshIntegrationProbe {
    let resources = DataSafetyResources(component: "app-refresh")
    let reader = GroupDiscoveryTestReader()
    let notificationCenter = NotificationCenter()
    let stagesEntered = TestEventCounter()
    let finished = TestEventCounter()
    lazy var groups = CloudKitGroupStore(
        reader: reader, defaults: resources.defaults, notificationCenter: notificationCenter
    )
    var context = MovieRatingWriteContext(
        groupId: GroupDiscoveryTestFixtures.context().id, activationID: UUID()
    )
    var runtimeID = UUID()
    var online = true
    var stageResults: [String: DomainRefreshResult] = [:]
    var beforeDiscovery: (@MainActor () async -> Void)?
    var sleep: (TimeInterval) async throws -> Void = { _ in throw CancellationError() }
    var gate: SnapshotBuildTestGate?
    var heldStage: String?
    var beforeStage: (@MainActor (String) async -> Void)?
    private(set) var stages: [String] = []
    private(set) var contexts: [MovieRatingWriteContext] = []
    private(set) var activeStages = 0
    private(set) var maximumActiveStages = 0
    private(set) var alignments: [MovieRatingWriteContext] = []
    private(set) var flushes: [Bool] = []
    private(set) var invalidations = 0
    private(set) var discoveryCalls = 0

    func configureKnownGroup() {
        let group = GroupDiscoveryTestFixtures.context()
        reader.add(group)
        GroupDiscoveryTestFixtures.cache(group, in: resources.defaults, center: notificationCenter)
        resources.defaults.set(group.id, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        resources.defaults.set(group.name, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupName)
        resources.defaults.set("Marc", forKey: GroupScopedStorage.UserDefaultsKey.selectedUserName)
    }

    func read(_ stage: String) async -> DomainRefreshResult {
        stages.append(stage)
        contexts.append(context)
        activeStages += 1
        maximumActiveStages = max(maximumActiveStages, activeStages)
        stagesEntered.increment()
        if heldStage == stage { await gate?.wait() }
        await beforeStage?(stage)
        activeStages -= 1
        finished.increment()
        return stageResults[stage] ?? .succeeded
    }

    func services() -> AppRefreshServices {
        AppRefreshServices(
            currentContext: { self.context },
            discover: {
                self.discoveryCalls += 1
                await self.beforeDiscovery?()
                return await self.groups.refresh()
            },
            isDiscoveryCurrent: { self.groups.isCurrent($0) },
            alignContext: { self.alignments.append($0) },
            flushPending: { _, retryRatings in self.flushes.append(retryRatings) },
            refreshMovies: { _, _ in await self.read("movies") },
            refreshMembers: { _, _ in await self.read("members") },
            refreshMovieNights: { _, _ in await self.read("movieNights") },
            refreshGoals: { _ in await self.read("goals") },
            invalidateReads: {
                self.invalidations += 1
                self.runtimeID = UUID()
            },
            networkIsAvailable: { self.online },
            sleep: { try await self.sleep($0) },
            invalidateDiscovery: { self.groups.invalidateDiscoverySession() }
        )
    }

    func activate(_ groupID: String?) {
        context = MovieRatingWriteContext(groupId: groupID, activationID: UUID())
    }

    func cleanup() throws {
        gate?.release()
        try resources.dispose()
    }
}
