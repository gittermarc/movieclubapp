import Foundation

extension GoalsStore {
    func syncFromCloud(context: MovieRatingWriteContext) async {
        if let performAppRefresh {
            guard isCurrent(context) else { return }
            await performAppRefresh(context, false)
            return
        }
        _ = await syncFromCloudResult(context: context)
    }

    func saveYearlyGoal(year: Int, target: Int, context: MovieRatingWriteContext, revision: UUID) async {
        let counted = beginSync(context: context, revision: revision)
        defer { if counted { endSync(context: context, revision: revision) } }
        do {
            try await cloudStore.saveGoal(year: year, target: target, groupId: context.groupId)
        } catch {
            guard isCurrent(context), activationRevision == revision else { return }
            print("CloudKit save yearly goal error: \(error)")
        }
    }

    func saveCustomGoals(_ payload: ViewingCustomGoalsPayload, context: MovieRatingWriteContext, revision: UUID) async {
        // An already accepted edit still belongs to its original group if the task starts late.
        // Only visible progress/error state is conditional on the active context.
        let counted = beginSync(context: context, revision: revision)
        defer { if counted { endSync(context: context, revision: revision) } }
        do {
            try await cloudStore.saveCustomGoals(payload, groupId: context.groupId)
        } catch {
            guard isCurrent(context), activationRevision == revision else { return }
            print("CloudKit save custom goals error: \(error)")
        }
    }
}
