import Foundation

extension MovieNightStore {
    /// Explicitly discard only a never-claimed local choice. A fresh server
    /// read is mandatory after a lost ACK; offline uncertainty keeps the intent.
    func retirePollFinalization(_ plan: MovieNightPollFinalizationPlan,
        authority: MovieNightPlanningAuthority) async -> MovieNightPollOutcome {
        do {
            guard authority.isCurrent, authority.context.groupId == plan.groupID,
                  authority.actorID == plan.actorID, isLoaded,
                  let poll = pollsByGroup[plan.groupID]?.first(where: { $0.id == plan.pollID }),
                  try poll.status() == .open else { return .invalidContext }
            let key = MovieNightPollIdentity.pollRecordName(groupID: plan.groupID, pollID: plan.pollID)
            guard !pollBusy.contains(key) else { throw MovieNightPollError.conflict }
            pollBusy.insert(key); pollPermits[key] = authority.permit
            defer { pollBusy.remove(key); pollPermits.removeValue(forKey: key) }
            let noop = try MovieNightPollCommand.updateInformation(baseline: poll, title: poll.title, note: poll.note)
            let source = try MovieNightPollSourceLease(command: noop, nights: self, permit: authority.permit, accepted: false)
            try await authority.verifyAccess()
            guard authority.isCurrent, !source.isRetired else { return .invalidContext }
            if let cloud = pollFinalizationCloud {
                let actual = try await cloud.readFinalizationSource(groupID: plan.groupID, pollID: plan.pollID,
                    isCurrent: { authority.isCurrent && !source.isRetired && !Task.isCancelled })
                guard authority.isCurrent, !source.isRetired else { return .invalidContext }
                guard try actual.poll.status() == .open, actual.poll.creatorID == plan.actorID,
                      actual.poll.resultEventID == plan.resultEvent.id else {
                    throw MovieNightPollFinalizationCloudError.sourceConflict
                }
            } else if cloudSyncCoordinator != nil {
                return .storageFailure("Zum Prüfen synchronisieren. Eine möglicherweise beanspruchte Auswahl bleibt erhalten.")
            }
            let receipt = try await finalizationPatch(authority: authority) {
                try await self.persistence.retireFinalizationIntent(plan, permit: authority.permit)
            }
            guard authority.isCurrent, !source.isRetired else { return .invalidContext }
            source.publish { publishFinalization(receipt) }
            return .confirmed(plan.operationID)
        } catch {
            guard authority.isCurrent, !Task.isCancelled else { return .invalidContext }
            switch error {
            case MovieNightPollError.permissionDenied, MovieNightPlanningError.permissionDenied: return .permissionDenied
            case MovieNightPollError.invalidContext, MovieNightPlanningError.invalidContext,
                 MovieNightCompletionError.superseded: return .invalidContext
            case is MovieNightPollFinalizationCloudError, MovieNightPollError.conflict,
                 MovieNightPollError.unreadable: return .conflict(error.localizedDescription)
            default: return .storageFailure("Zum Prüfen synchronisieren. Die ursprüngliche Auswahl bleibt erhalten.")
            }
        }
    }
}
