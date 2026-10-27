import Foundation

extension MovieNightStore {
    func apply(_ change: MovieNightEventChange, authority: MovieNightPlanningAuthority) async -> MovieNightPlanningOutcome {
        await commitPlanning(.change(change), authority: authority)
    }

    func answer(_ change: MovieNightAnswerChange, authority: MovieNightPlanningAuthority) async -> MovieNightPlanningOutcome {
        await commitPlanning(.answer(change), authority: authority)
    }

    private func commitPlanning(_ command: MovieNightPlanningCommand,
                                authority: MovieNightPlanningAuthority) async -> MovieNightPlanningOutcome {
        let key = MovieNightEventQueueKey(groupId: command.groupID, eventId: command.eventID)
        var sourceLease: MovieNightPlanningSourceLease?
        do {
            guard authority.isCurrent, authority.context.groupId == command.groupID,
                  let actor = authority.actorID else { throw MovieNightPlanningError.invalidContext }
            let source = try authority.bind(command)
            sourceLease = source
            guard !planningBusy.contains(key) else { throw MovieNightPlanningError.conflict }
            guard completionPermits.isEmpty,
                  try planningIsBlocked?(command.groupID, command.eventID) != true else {
                throw MovieNightPlanningError.completionInProgress
            }
            planningBusy.insert(key)
            planningPermits[key] = authority.permit
            defer { planningBusy.remove(key); planningPermits.removeValue(forKey: key) }
            await initialLoadTask?.value
            guard authority.isCurrent, isLoaded else { throw MovieNightPlanningError.invalidContext }
            try validatePlanning(command, actorID: actor)
            try await authority.verifyAccess()
            guard authority.isCurrent else { throw MovieNightPlanningError.invalidContext }
            guard source.isCurrent else { throw MovieNightPlanningError.conflict }
            try validatePlanning(command, actorID: actor)
            let previous = persistenceTask
            let cloudPending = cloudSyncCoordinator != nil
            let operation = Task { @MainActor () -> Result<MovieNightLocalPersistence.PlanningReceipt, Error> in
                await previous?.value
                do {
                    guard authority.isCurrent, !Task.isCancelled else { throw MovieNightPlanningError.invalidContext }
                    guard source.isCurrent else { throw MovieNightPlanningError.conflict }
                    try self.validatePlanning(command, actorID: actor)
                    let result = try await self.persistence.commitPlanning(command, actorID: actor,
                        activationID: authority.context.activationID, profileActivationID: authority.profileActivationID,
                        cloudPending: cloudPending, permit: authority.permit)
                    return .success(result)
                } catch { return .failure(error) }
            }
            persistenceTask = Task { _ = await operation.value }
            let permit = authority.permit
            let result = await withTaskCancellationHandler(operation: { await operation.value },
                onCancel: { permit.invalidate() })
            guard authority.isCurrent, !Task.isCancelled else { throw MovieNightPlanningError.invalidContext }
            let receipt = try result.get()
            // The actor confirmed this exact receipt; publish only its target.
            adoptPlanningRecords(receipt.snapshot.planningRecords)
            if let record = receipt.record {
                if let event = record.event {
                    var list = eventsByGroup[record.groupID] ?? []
                    // Idempotent old retries must not publish their older event.
                    if let actual = receipt.snapshot.eventsByGroup[record.groupID]?.first(where: { $0.id == event.id }),
                       let index = list.firstIndex(where: { $0.id == event.id }) { list[index] = actual }
                    source.publish {
                        eventsByGroup[record.groupID] = list.sorted { $0.proposedStart < $1.proposedStart }
                        reminderDomainDidChange?(.localEventChanged(groupID: record.groupID, eventID: event.id))
                    }
                }
                if let response = record.response,
                   let actual = receipt.snapshot.responsesByGroup[record.groupID]?.first(where: { $0.id == response.id }) {
                    var list = responsesByGroup[record.groupID] ?? []
                    list.removeAll { $0.id == response.id }
                    list.append(actual)
                    responsesByGroup[record.groupID] = list
                    reminderDomainDidChange?(.localEventChanged(groupID: record.groupID,
                        eventID: response.eventId))
                }
                if let activity = record.activity,
                   !(activityByGroup[record.groupID] ?? []).contains(where: { $0.id == activity.id }) {
                    appendActivity(activity, groupId: record.groupID)
                }
                restorePlanningSeeds(receipt.snapshot)
                guard authority.isCurrent else { return .invalidContext }
                planningIssuesByEvent.removeValue(forKey: key)
                localPersistenceError = nil
                return record.cloudPending ? .acceptedPendingSync(command.id) : .confirmed(command.id)
            }
            return .unchanged
        } catch {
            if authority.contextIsCurrent, sourceLease?.isRetired == true {
                let message = MovieNightPlanningError.conflict.localizedDescription
                planningIssuesByEvent[key] = message
                return .conflict(message)
            }
            guard authority.isCurrent, !Task.isCancelled else { return .invalidContext }
            let outcome: MovieNightPlanningOutcome
            switch error {
            case MovieNightPlanningError.permissionDenied: outcome = .permissionDenied
            case MovieNightPlanningError.invalidContext, MovieNightCompletionError.superseded: outcome = .invalidContext
            case MovieNightPlanningError.conflict, MovieNightPlanningError.unreadable,
                 MovieNightPlanningError.completionInProgress: outcome = .conflict(error.localizedDescription)
            case let failure as GroupDiscoveryFailure where failure.kind == .permissionDenied: outcome = .permissionDenied
            default: outcome = .storageFailure(error.localizedDescription)
            }
            planningIssuesByEvent[key] = outcome.message
            return outcome
        }
    }

    private func validatePlanning(_ command: MovieNightPlanningCommand, actorID: UUID) throws {
        guard !planningRecords.contains(where: {
            $0.groupID == command.groupID && $0.eventID == command.eventID && $0.sourceRemoved == true
        }) else { throw MovieNightPlanningError.conflict }
        guard let event = eventsByGroup[command.groupID]?.first(where: { $0.id == command.eventID }),
              event.groupId == command.groupID else { throw MovieNightPlanningError.conflict }
        if let saved = planningRecords.first(where: { $0.id == command.id }) {
            guard saved.command == command, saved.actorID == actorID else { throw MovieNightPlanningError.conflict }
            return
        }
        guard event.completionPayload == nil else { throw MovieNightPlanningError.conflict }
        switch command {
        case .change(let change): _ = try change.apply(to: event, actorID: actorID)
        case .answer(let answer):
            _ = try answer.response(event: event, current: response(for: command.groupID,
                eventId: command.eventID, userId: actorID), actorID: actorID)
        }
    }
}
