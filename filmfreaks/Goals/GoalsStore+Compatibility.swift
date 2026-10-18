import Foundation

/// Existing local/test entry points keep their group-scoped API. Live views use explicit contexts.
extension GoalsStore {
    private func legacyContext(groupId: String?, switching: Bool = false) -> MovieRatingWriteContext? {
        if let contextProvider {
            let context = contextProvider()
            guard context.groupId == groupId else { return nil }
            activate(context: context)
            return context
        }
        if let activeContext, activeContext.groupId == groupId { return activeContext }
        guard activeContext == nil || switching else { return nil }
        let context = MovieRatingWriteContext(groupId: groupId, activationID: UUID())
        activate(context: context)
        return context
    }

    func loadYearlyGoals(groupId: String? = nil) {
        _ = legacyContext(groupId: groupId, switching: true)
    }

    func loadCustomGoals(groupId: String?) {
        _ = legacyContext(groupId: groupId, switching: true)
    }

    func setYearlyTarget(_ target: Int, selectedYear: Int, groupId: String?) {
        guard let context = legacyContext(groupId: groupId) else { return }
        setYearlyTarget(target, selectedYear: selectedYear, context: context)
    }

    func upsertCustomGoal(_ goal: ViewingCustomGoal, groupId: String?) {
        guard let context = legacyContext(groupId: groupId) else { return }
        upsertCustomGoal(goal, context: context)
    }

    func deleteCustomGoal(_ goal: ViewingCustomGoal, groupId: String?) {
        guard let context = legacyContext(groupId: groupId) else { return }
        deleteCustomGoal(goal, context: context)
    }

    func syncFromCloud(groupId: String?) async {
        guard let context = legacyContext(groupId: groupId) else { return }
        await syncFromCloud(context: context)
    }
}
