import Foundation
import CloudKit

extension MovieNightStore {
    func preparePollFinalization(poll: MovieNightPoll, optionID: UUID,
        authority: MovieNightPlanningAuthority, memberIDs: [UUID], actorName: String,
        now: Date = .now) throws -> MovieNightPollFinalizationPlan {
        guard authority.isCurrent, authority.context.groupId == poll.groupId,
              let actor = authority.actorID, actor == poll.creatorID, isLoaded,
              pollsByGroup[poll.groupId]?.first(where: { $0.id == poll.id }) == poll else {
            throw MovieNightPollError.invalidContext
        }
        if let saved = pollFinalizations.first(where: { $0.groupID == poll.groupId && $0.pollID == poll.id && !$0.isRetired }) {
            guard saved.plan.actorID == actor, saved.plan.selectedOptionID == optionID,
                  saved.plan.baseline == poll, !saved.targetRemoved else { throw MovieNightPollError.conflict }
            return saved.plan
        }
        return try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: optionID,
            actorID: actor, actorName: actorName, memberIDs: Set(memberIDs),
            ballots: (pollBallotsByGroup[poll.groupId] ?? []).filter { $0.pollID == poll.id }, now: now)
            .canonicalized()
    }

    func finalizePoll(_ original: MovieNightPollFinalizationPlan,
        authority: MovieNightPlanningAuthority, now: Date? = nil,
        decisionClock: (@MainActor () -> Date)? = nil) async -> MovieNightPollOutcome {
        var lease: MovieNightPollFinalizationLease?
        do {
            let plan = try original.canonicalized()
            try plan.validate()
            guard authority.isCurrent, authority.context.groupId == plan.groupID,
                  authority.actorID == plan.actorID else { return .invalidContext }
            await initialLoadTask?.value
            guard authority.isCurrent, isLoaded else { return .invalidContext }
            if plan.isFilm {
                await persistenceTask?.value
                let snapshot = try await persistence.loadConfirmed()
                guard authority.isCurrent else { return .invalidContext }
                if let pending = snapshot.pollFinalizations.first(where: { $0.plan == plan && !$0.isRetired })?.pendingFilmApplication {
                    return await reapplyFilmPollFinalization(plan, baseline: pending.eventBaseline, authority: authority)
                }
            }
            let key = MovieNightPollIdentity.pollRecordName(groupID: plan.groupID, pollID: plan.pollID)
            guard !pollBusy.contains(key) else { throw MovieNightPollError.conflict }
            pollBusy.insert(key); pollPermits[key] = authority.permit
            defer { pollBusy.remove(key); pollPermits.removeValue(forKey: key) }
            if plan.isFilm {
                let eventKey = MovieNightEventQueueKey(groupId: plan.groupID, eventId: plan.resultEvent.id)
                guard !filmPollWrites.values.contains(eventKey) else { throw MovieNightPollError.conflict }
                filmPollWrites[plan.operationID] = eventKey
            }
            defer { if plan.isFilm { filmPollWrites.removeValue(forKey: plan.operationID) } }
            let source = try authority.bindFinalization(plan)
            lease = source
            try await authority.verifyAccess()
            guard authority.isCurrent, !source.isRetired else { return .invalidContext }
            if plan.isFilm, (try? pollsByGroup[plan.groupID]?.first(where: { $0.id == plan.pollID })?.finalizationPlan()) == nil {
                try validateFilmFinalizationAdmission(plan, authority: authority, checkEvaluation: true)
            }
            var receipt = try await finalizationPatch(authority: authority) {
                // Recheck the first choice after access and the previous writer.
                // Durable work may already have won a server claim and must be
                // reconciled before treating a late ballot or expiry as a veto.
                if !plan.isFilm, !self.pollFinalizations.contains(where: { !$0.isRetired && $0.plan == plan }),
                   self.pollsByGroup[plan.groupID]?.first(where: { $0.id == plan.pollID }) == plan.baseline {
                    try self.validateOpenDatePlan(plan, authority: authority, now: decisionClock?() ?? now ?? .now)
                }
                return try await self.persistence.commitFinalizationIntent(plan,
                    activationID: authority.context.activationID, profileActivationID: authority.profileActivationID,
                    permit: authority.permit)
            }
            guard authority.isCurrent else { return .invalidContext }
            publishFinalization(receipt, lease: source)
            if receipt.record.phase == .resolved {
                let event = receipt.snapshot.eventsByGroup[plan.groupID]?.first(where: { $0.id == plan.resultEvent.id })
                guard !receipt.record.targetRemoved, try event.map({ plan.isFilm ? try plan.hasAppliedProof($0) : $0 == plan.resultEvent }) == true else {
                    throw MovieNightPollFinalizationCloudError.targetConflict
                }
                if receipt.record.cloudPending, pollFinalizationCloud != nil {
                    let activity = receipt.snapshot.activityByGroup[plan.groupID]?.first { $0.id == plan.operationID }
                    _ = cloudSyncCoordinator?.retryFinalization(plan, activity: activity)
                }
                return receipt.record.cloudPending ? .acceptedPendingSync(plan.operationID) : .confirmed(plan.operationID)
            }
            let claimed: MovieNightPoll
            if let cloud = pollFinalizationCloud {
                let current: @MainActor () -> Bool = { authority.isCurrent && !source.isRetired && !Task.isCancelled }
                let actual = try await cloud.readFinalizationSource(groupID: plan.groupID,
                    pollID: plan.pollID, isCurrent: current)
                guard current() else { return .invalidContext }
                if try actual.poll.finalizationPlan() != plan {
                    guard actual.poll == plan.baseline else { throw MovieNightPollFinalizationCloudError.sourceConflict }
                    if let decision = plan.filmDecision {
                        guard let candidates = authority.filmCandidates,
                              authority.currentMemberIDs == Set(plan.memberIDs) else { throw MovieNightPollError.invalidContext }
                        let evaluation = try MovieNightFilmPollEvaluation.project(poll: actual.poll,
                            ballots: actual.ballots, currentMemberIDs: authority.currentMemberIDs,
                            ownMemberID: plan.actorID, candidates: candidates)
                        guard evaluation == decision.evaluation else { throw MovieNightPollFinalizationCloudError.sourceConflict }
                        try validateFilmFinalizationAdmission(plan, authority: authority, checkEvaluation: true)
                    } else {
                        let evaluation = try MovieNightDatePollEvaluation.project(poll: actual.poll,
                            ballots: actual.ballots, currentMemberIDs: Set(plan.memberIDs), ownMemberID: plan.actorID)
                        // Equal totals and revisions alone do not prove that the
                        // same people still have the same choices. An existing
                        // exact server claim above remains authoritative.
                        guard evaluation == plan.evaluation, plan.matchesReviewedDateVotes(actual.ballots) else {
                            throw MovieNightPollFinalizationCloudError.sourceConflict
                        }
                    }
                }
                try await authority.verifyAccess()
                guard current() else { return .invalidContext }
                if !plan.isFilm, actual.poll == plan.baseline {
                    try validateOpenDatePlan(plan, authority: authority, now: decisionClock?() ?? now ?? .now)
                }
                claimed = try await cloud.claimFinalization(plan, isCurrent: current)
                guard current() else { return .invalidContext }
            } else {
                guard cloudSyncCoordinator == nil else {
                    throw MovieNightPollError.invalidInput("Zum Festlegen synchronisieren. Die verbindliche Cloudannahme ist noch nicht verfügbar.")
                }
                if let existing = receipt.record.poll { claimed = existing }
                else { claimed = try plan.claimedPoll }
            }
            receipt = try await finalizationPatch(authority: authority) {
                let instant = decisionClock?() ?? now ?? .now
                if !plan.isFilm, self.pollFinalizationCloud == nil,
                   self.pollsByGroup[plan.groupID]?.first(where: { $0.id == plan.pollID }) == plan.baseline {
                    try self.validateOpenDatePlan(plan, authority: authority, now: instant)
                }
                return try await self.persistence.acceptFinalizationClaim(plan, poll: claimed, permit: authority.permit,
                    requireFuture: self.pollFinalizationCloud == nil, now: instant)
            }
            guard authority.isCurrent else { return .invalidContext }
            publishFinalization(receipt, lease: source)
            try validateFilmFinalizationAdmission(plan, authority: authority, poll: claimed)
            if let cloud = pollFinalizationCloud {
                try await cloud.checkFinalizationTarget(plan, poll: claimed,
                    isCurrent: { authority.isCurrent && !source.isRetired && !Task.isCancelled })
                guard authority.isCurrent, !source.isRetired else { return .invalidContext }
            }
            try await authority.verifyAccess()
            guard authority.isCurrent, !source.isRetired else { return .invalidContext }
            try validateFilmFinalizationAdmission(plan, authority: authority, poll: claimed)
            receipt = try await finalizationPatch(authority: authority) {
                try await self.persistence.commitFinalizationEvent(plan,
                    cloudPending: self.pollFinalizationCloud != nil, permit: authority.permit)
            }
            guard authority.isCurrent else { return .invalidContext }
            publishFinalization(receipt, lease: source)
            if pollFinalizationCloud != nil {
                let activity = receipt.snapshot.activityByGroup[plan.groupID]?.first { $0.id == plan.operationID }
                guard cloudSyncCoordinator?.retryFinalization(plan, activity: activity) == true else {
                    pollIssuesByGroup[plan.groupID] = "Filmabend lokal gespeichert. Die ausstehende Zustellung wird aus dem Übernahmebeleg wiederaufgenommen."
                    return .acceptedPendingSync(plan.operationID)
                }
                return .acceptedPendingSync(plan.operationID)
            }
            let resolved = try plan.resolvedPoll(deliveryAttemptID: nil,
                filmApplications: claimed.filmApplications())
            receipt = try await finalizationPatch(authority: authority) {
                try await self.persistence.finishFinalization(plan, poll: resolved, permit: authority.permit)
            }
            guard authority.isCurrent else { return .invalidContext }
            publishFinalization(receipt, lease: source)
            return .confirmed(plan.operationID)
        } catch {
            if authority.contextIsCurrent, lease?.isRetired == true {
                return .conflict(MovieNightPollFinalizationCloudError.sourceConflict.localizedDescription)
            }
            guard authority.isCurrent, !Task.isCancelled else { return .invalidContext }
            switch error {
            case let failure as CKError where failure.code == .permissionFailure: return .permissionDenied
            case MovieNightPollError.permissionDenied, MovieNightPlanningError.permissionDenied: return .permissionDenied
            case MovieNightPollError.invalidContext, MovieNightPlanningError.invalidContext,
                 MovieNightCompletionError.superseded: return .invalidContext
            case is MovieNightPollFinalizationCloudError, MovieNightPollError.conflict,
                 MovieNightPollError.unreadable, MovieNightPollError.invalidInput: return .conflict(error.localizedDescription)
            default: return .storageFailure("Zum Festlegen synchronisieren und denselben Auftrag erneut prüfen. \(MovieNightPollCloudIssue.displayMessage(for: error.localizedDescription))")
            }
        }
    }

    private func validateOpenDatePlan(_ plan: MovieNightPollFinalizationPlan,
                                      authority: MovieNightPlanningAuthority, now: Date) throws {
        guard authority.currentMemberIDs == Set(plan.memberIDs),
              plan.matchesReviewedDateVotes(pollBallotsByGroup[plan.groupID] ?? []) else {
            throw MovieNightPollError.conflict
        }
        guard plan.resultEvent.proposedStart > now else {
            throw MovieNightPollError.invalidInput("Dieser Termin ist inzwischen vergangen. Prüfe einen anderen Termin.")
        }
    }

    func finalizationPatch(authority: MovieNightPlanningAuthority,
        operation: @escaping @MainActor () async throws -> MovieNightLocalPersistence.FinalizationReceipt
    ) async throws -> MovieNightLocalPersistence.FinalizationReceipt {
        let previous = persistenceTask
        let task = Task { @MainActor () -> Result<MovieNightLocalPersistence.FinalizationReceipt, Error> in
            await previous?.value
            do {
                guard authority.isCurrent, !Task.isCancelled else { throw MovieNightPollError.invalidContext }
                return .success(try await operation())
            } catch { return .failure(error) }
        }
        persistenceTask = Task { _ = await task.value }
        let permit = authority.permit
        let result = await withTaskCancellationHandler(operation: { await task.value }, onCancel: { permit.invalidate() })
        guard authority.isCurrent, !Task.isCancelled else { throw MovieNightPollError.invalidContext }
        return try result.get()
    }

    func publishFinalization(_ receipt: MovieNightLocalPersistence.FinalizationReceipt,
        lease: MovieNightPollFinalizationLease? = nil) {
        let plan = receipt.record.plan
        let publish = {
            self.pollFinalizations = receipt.snapshot.pollFinalizations
            if let poll = receipt.snapshot.pollsByGroup[plan.groupID]?.first(where: { $0.id == plan.pollID }) {
                var values = self.pollsByGroup[plan.groupID] ?? []
                values.removeAll { $0.id == plan.pollID }; values.append(poll)
                self.pollsByGroup[plan.groupID] = values
            }
            if let event = receipt.snapshot.eventsByGroup[plan.groupID]?.first(where: { $0.id == plan.resultEvent.id }) {
                var values = self.eventsByGroup[plan.groupID] ?? []
                values.removeAll { $0.id == event.id }; values.append(event)
                self.eventsByGroup[plan.groupID] = values.sorted { $0.proposedStart < $1.proposedStart }
                self.reminderDomainDidChange?(.localEventChanged(groupID: plan.groupID, eventID: event.id))
            }
            if let activity = receipt.snapshot.activityByGroup[plan.groupID]?.first(where: { $0.id == plan.operationID }),
               !(self.activityByGroup[plan.groupID] ?? []).contains(where: { $0.id == activity.id }) {
                self.activityByGroup[plan.groupID, default: []].append(activity)
            }
        }
        if let lease { lease.publish(publish) } else { publish() }
    }
}
