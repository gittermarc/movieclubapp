import Foundation
import Combine

protocol GoalsCloudSyncing {
    func fetchGoals(forGroupId groupId: String?) async throws -> [Int: Int]
    func saveGoal(year: Int, target: Int, groupId: String?) async throws
    func fetchCustomGoals(forGroupId groupId: String?) async throws -> ViewingCustomGoalsPayload
    func saveCustomGoals(_ payload: ViewingCustomGoalsPayload, groupId: String?) async throws
}

extension CloudKitGoalStore: GoalsCloudSyncing {}

/// One owner per app environment; suspended operations keep their original activation.
@MainActor
final class GoalsStore: ObservableObject {
    @Published private(set) var goalsByYear: [Int: Int] = [:]
    @Published private(set) var customGoals: [ViewingCustomGoal] = []
    @Published private(set) var syncCount = 0
    @Published private(set) var activeContext: MovieRatingWriteContext?

    var isSyncingGoals: Bool { syncCount > 0 }
    let legacyYearlyGoalsStorageKey = GroupScopedStorage.UserDefaultsKey.legacyYearlyGoals
    let defaultYearlyGoal = 50
    let userDefaults: UserDefaults
    let cloudStore: any GoalsCloudSyncing
    let contextProvider: (() -> MovieRatingWriteContext)?
    var activationRevision = UUID()
    var yearlyRevision = UUID()
    var customRevision = UUID()
    var refreshTask: Task<DomainRefreshResult, Never>?
    var refreshID: UUID?
    var refreshKey: GoalsRefreshKey?
    var refreshSessionID = UUID()
    var performAppRefresh: (@MainActor (MovieRatingWriteContext, Bool) async -> Void)?
    var writeTails: [String: (id: UUID, task: Task<Void, Never>)] = [:]

    init(
        userDefaults: UserDefaults? = nil,
        cloudStore: (any GoalsCloudSyncing)? = nil,
        contextProvider: (() -> MovieRatingWriteContext)? = nil
    ) {
        if let userDefaults {
            self.userDefaults = userDefaults
        } else if DataSafetyRuntime.requiresIsolation {
            guard let defaults = UserDefaults(suiteName: "filmfreaks.isolated.goals.\(UUID().uuidString)") else {
                preconditionFailure("Isolierte Ziele-Einstellungen konnten nicht geöffnet werden.")
            }
            self.userDefaults = defaults
        } else {
            self.userDefaults = DataSafetyRuntime.defaults
        }
        if let cloudStore {
            self.cloudStore = cloudStore
        } else if DataSafetyRuntime.allowsLiveServices {
            self.cloudStore = CloudKitGoalStore.shared
        } else {
            self.cloudStore = IsolatedGoalsCloudStore()
        }
        self.contextProvider = contextProvider
    }

    func activate(context: MovieRatingWriteContext) {
        guard contextProvider.map({ $0() == context }) ?? true else { return }
        guard activeContext != context else { return }
        refreshTask?.cancel()
        activationRevision = UUID()
        yearlyRevision = UUID()
        customRevision = UUID()
        syncCount = 0
        activeContext = context
        goalsByYear = readYearlyGoals(groupId: context.groupId)
        customGoals = readCustomGoals(groupId: context.groupId)
    }

    func invalidateRefreshSession() {
        refreshSessionID = UUID()
        refreshTask?.cancel()
    }

    func isCurrent(_ context: MovieRatingWriteContext) -> Bool {
        activeContext == context && (contextProvider.map({ $0() == context }) ?? true)
    }

    func setYearlyTarget(_ target: Int, selectedYear: Int, context: MovieRatingWriteContext) {
        guard isCurrent(context) else { return }
        let clamped = max(1, target)
        yearlyRevision = UUID()
        goalsByYear[selectedYear] = clamped
        persistYearlyGoals(goalsByYear, groupId: context.groupId)
        let revision = activationRevision
        enqueueWrite(key: "\(yearlyGoalsStorageKey(for: context.groupId)).\(selectedYear)") {
            await self.saveYearlyGoal(year: selectedYear, target: clamped, context: context, revision: revision)
        }
    }

    func upsertCustomGoal(_ goal: ViewingCustomGoal, context: MovieRatingWriteContext) {
        guard isCurrent(context) else { return }
        var next = customGoals
        if let index = next.firstIndex(where: { $0.id == goal.id }) {
            next[index] = goal
        } else if let key = goal.uniqueKey, let index = next.firstIndex(where: { $0.uniqueKey == key }) {
            var updated = goal
            updated.id = next[index].id
            updated.createdAt = next[index].createdAt
            next[index] = updated
        } else {
            next.append(goal)
        }
        commitCustomGoals(next, context: context)
    }

    func deleteCustomGoal(_ goal: ViewingCustomGoal, context: MovieRatingWriteContext) {
        guard isCurrent(context) else { return }
        commitCustomGoals(customGoals.filter { $0.id != goal.id }, context: context)
    }

    private func commitCustomGoals(_ goals: [ViewingCustomGoal], context: MovieRatingWriteContext) {
        customRevision = UUID()
        customGoals = stableDedupe(goals)
        let payload = ViewingCustomGoalsPayload(version: 3, goals: customGoals)
        persistCustomGoals(payload, groupId: context.groupId)
        let revision = activationRevision
        // Capture before the task or a group switch can replace the visible array.
        enqueueWrite(key: customGoalsStorageKey(for: context.groupId)) {
            await self.saveCustomGoals(payload, context: context, revision: revision)
        }
    }

    func sortedGoals(activeIn selectedYear: Int) -> [ViewingCustomGoal] {
        customGoals.filter { $0.isActive(in: selectedYear) }.sorted { lhs, rhs in
            if lhs.type != rhs.type { return lhs.type.rawValue < rhs.type.rawValue }
            return lhs.createdAt < rhs.createdAt
        }
    }

    func stableDedupe(_ goals: [ViewingCustomGoal]) -> [ViewingCustomGoal] {
        var seen: Set<String> = []
        return goals.sorted { $0.createdAt < $1.createdAt }.filter { goal in
            guard let key = goal.uniqueKey else { return true }
            return seen.insert(key).inserted
        }
    }

    func beginSync(context: MovieRatingWriteContext, revision: UUID) -> Bool {
        guard isCurrent(context), activationRevision == revision else { return false }
        syncCount += 1
        return true
    }

    func applyRemoteYearly(_ goals: [Int: Int], groupId: String?) {
        goalsByYear = goals
        persistYearlyGoals(goals, groupId: groupId)
    }

    func applyRemoteCustom(_ payload: ViewingCustomGoalsPayload, groupId: String?) {
        customGoals = stableDedupe(payload.goals)
        persistCustomGoals(ViewingCustomGoalsPayload(version: 3, goals: customGoals), groupId: groupId)
    }

    func endSync(context: MovieRatingWriteContext, revision: UUID) {
        guard isCurrent(context), activationRevision == revision else { return }
        syncCount = max(0, syncCount - 1)
    }
}

private struct IsolatedGoalsCloudStore: GoalsCloudSyncing {
    func fetchGoals(forGroupId groupId: String?) async throws -> [Int: Int] { [:] }
    func saveGoal(year: Int, target: Int, groupId: String?) async throws {}
    func fetchCustomGoals(forGroupId groupId: String?) async throws -> ViewingCustomGoalsPayload {
        ViewingCustomGoalsPayload()
    }
    func saveCustomGoals(_ payload: ViewingCustomGoalsPayload, groupId: String?) async throws {}
}
