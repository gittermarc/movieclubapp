import Foundation

extension GoalsStore {
    /// Simultaneous requests await one fetch. Reopening may explicitly fetch again.
    func syncFromCloud(context: MovieRatingWriteContext) async {
        guard isCurrent(context) else { return }
        if let refreshTask {
            await refreshTask.value
            return
        }
        let id = UUID()
        let revision = activationRevision
        let yearlyAtStart = yearlyRevision
        let customAtStart = customRevision
        let yearlyWriteWasPending = hasPendingYearlyWrites(groupId: context.groupId)
        let customWriteWasPending = hasPendingCustomWrites(groupId: context.groupId)
        refreshID = id
        let task = Task { [weak self] in
            guard let self, self.beginSync(context: context, revision: revision) else { return }
            defer { self.endSync(context: context, revision: revision) }
            do {
                let yearly = try await self.cloudStore.fetchGoals(forGroupId: context.groupId)
                guard self.isCurrent(context), self.activationRevision == revision, !Task.isCancelled else { return }
                let custom = try await self.cloudStore.fetchCustomGoals(forGroupId: context.groupId)
                guard self.isCurrent(context), self.activationRevision == revision, !Task.isCancelled else { return }
                // A fetch started before an edit cannot undo the locally accepted edit.
                if self.yearlyRevision == yearlyAtStart, !yearlyWriteWasPending,
                   !self.hasPendingYearlyWrites(groupId: context.groupId) {
                    self.applyRemoteYearly(yearly, groupId: context.groupId)
                }
                if self.customRevision == customAtStart, !customWriteWasPending,
                   !self.hasPendingCustomWrites(groupId: context.groupId) {
                    self.applyRemoteCustom(custom, groupId: context.groupId)
                }
            } catch {
                guard self.isCurrent(context), self.activationRevision == revision else { return }
                print("CloudKit syncFromCloud error: \(error)")
            }
        }
        refreshTask = task
        await task.value
        guard refreshID == id else { return }
        refreshTask = nil
        refreshID = nil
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
