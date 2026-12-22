import Foundation

extension MovieNightStore {
    /// PR 5 consumes this command boundary; no surface, event, activity, movie or
    /// rating is created here. The original authority is never recaptured.
    func performPoll(_ original: MovieNightPollCommand, authority: MovieNightPlanningAuthority,
                     now: Date? = nil,
                     publicationClock: (@MainActor () -> Date)? = nil) async -> MovieNightPollOutcome {
        var source: MovieNightPollSourceLease?
        do {
            let command = try original.canonicalized()
            guard authority.isCurrent, authority.context.groupId == command.groupID,
                  let actor = authority.actorID else { throw MovieNightPollError.invalidContext }
            await initialLoadTask?.value
            guard authority.isCurrent, isLoaded else { throw MovieNightPollError.invalidContext }
            let lease = try authority.bindPoll(command)
            source = lease
            let key = pollMutationKey(command)
            guard !pollBusy.contains(key) else { throw MovieNightPollError.conflict }
            pollBusy.insert(key)
            pollPermits[key] = authority.permit
            if let eventID = command.filmEventID {
                filmPollWrites[command.id] = MovieNightEventQueueKey(groupId: command.groupID, eventId: eventID)
            }
            defer {
                pollBusy.remove(key); pollPermits.removeValue(forKey: key)
                filmPollWrites.removeValue(forKey: command.id)
            }
            try validatePollCommand(command, actorID: actor, now: now ?? .now)
            try await authority.verifyAccess()
            guard authority.isCurrent else { throw MovieNightPollError.invalidContext }
            guard lease.isCurrent else { throw MovieNightPollError.conflict }
            try validatePollCommand(command, actorID: actor, now: now ?? .now)
            let previous = persistenceTask
            let pending = cloudSyncCoordinator != nil
            let operation = Task { @MainActor () -> Result<MovieNightLocalPersistence.PollReceipt, Error> in
                await previous?.value
                do {
                    guard authority.isCurrent, !Task.isCancelled else { throw MovieNightPollError.invalidContext }
                    guard lease.isCurrent else { throw MovieNightPollError.conflict }
                    try self.validatePollCommand(command, actorID: actor, now: now ?? .now)
                    // Re-sample after access verification and the prior write. commitPoll checks
                    // an exact receipt first, then validates fresh/retried writes with this time.
                    let publicationTime = publicationClock?() ?? now
                    return .success(try await self.persistence.commitPoll(command, actorID: actor,
                        activationID: authority.context.activationID, profileActivationID: authority.profileActivationID,
                        cloudPending: pending, permit: authority.permit, now: publicationTime))
                } catch { return .failure(error) }
            }
            persistenceTask = Task { _ = await operation.value }
            let permit = authority.permit
            let result = await withTaskCancellationHandler(operation: { await operation.value },
                onCancel: { permit.invalidate() })
            guard authority.isCurrent, !Task.isCancelled else { throw MovieNightPollError.invalidContext }
            let receipt = try result.get()
            guard let record = receipt.record else { return .unchanged }
            lease.publish { publishPollReceipt(record, snapshot: receipt.snapshot) }
            restorePollSeeds(receipt.snapshot)
            guard authority.isCurrent else { return .invalidContext }
            localPersistenceError = nil
            return record.cloudPending ? .acceptedPendingSync(command.id) : .confirmed(command.id)
        } catch {
            if authority.contextIsCurrent, source?.isRetired == true {
                return .conflict(MovieNightPollError.conflict.localizedDescription)
            }
            guard authority.isCurrent, !Task.isCancelled else { return .invalidContext }
            switch error {
            case MovieNightPollError.permissionDenied, MovieNightPlanningError.permissionDenied: return .permissionDenied
            case MovieNightPollError.invalidContext, MovieNightPlanningError.invalidContext,
                 MovieNightCompletionError.superseded: return .invalidContext
            case MovieNightPollError.conflict, MovieNightPollError.unreadable,
                 MovieNightPollError.invalidInput: return .conflict(error.localizedDescription)
            default: return .storageFailure(error.localizedDescription)
            }
        }
    }

    private func pollMutationKey(_ command: MovieNightPollCommand) -> String {
        if case .ballot(_, _, let ballot) = command.mutation {
            return MovieNightPollQueueKey.ballotRecordID(groupID: command.groupID,
                pollID: command.pollID, memberID: ballot.memberID)
        }
        return MovieNightPollQueueKey.pollRecordID(groupID: command.groupID, pollID: command.pollID)
    }

    private func validatePollCommand(_ command: MovieNightPollCommand, actorID: UUID, now: Date) throws {
        guard !pollRecords.contains(where: { record in
            record.groupID == command.groupID && record.pollID == command.pollID && record.sourceRemoved == true
                && (record.poll != nil || (command.memberID != nil && record.ballot?.memberID == command.memberID))
        }) else { throw MovieNightPollError.conflict }
        guard !pollRemovedKeys.contains(MovieNightPollIdentity.pollRecordName(groupID: command.groupID,
            pollID: command.pollID)) else { throw MovieNightPollError.conflict }
        if let saved = pollRecords.first(where: { $0.id == command.id && $0.groupID == command.groupID }) {
            guard saved.command == command, saved.actorID == actorID, saved.sourceRemoved != true else {
                throw MovieNightPollError.conflict
            }
            return
        }
        guard !pollStoredIssues.contains(where: { $0.blocks(groupID: command.groupID, pollID: command.pollID) }) else {
            throw MovieNightPollError.unreadable
        }
        if let eventID = command.filmEventID {
            guard try planningIsBlocked?(command.groupID, eventID) != true,
                  completionPermits.isEmpty else { throw MovieNightPollError.conflict }
            let matches = (eventsByGroup[command.groupID] ?? []).filter { $0.id == eventID }
            guard matches.count == 1 else { throw MovieNightPollError.conflict }
            try MovieNightFilmPollEventEligibility.validate(command.targetPoll, event: matches.first,
                actorID: actorID, creating: command.createsPoll)
        }
        if case .create(let candidate) = command.mutation, try candidate.kind() == .date {
            guard !(pollsByGroup[command.groupID] ?? []).contains(where: { $0.resultEventID == candidate.resultEventID }),
                  !(eventsByGroup[command.groupID] ?? []).contains(where: { $0.id == candidate.resultEventID }) else {
                throw MovieNightPollError.conflict
            }
        }
        let poll = pollsByGroup[command.groupID]?.first { $0.id == command.pollID }
        let ballot: MovieNightPollBallot?
        if case .ballot(_, _, let replacement) = command.mutation {
            ballot = pollBallotsByGroup[command.groupID]?.first {
                $0.pollID == command.pollID && $0.memberID == replacement.memberID
            }
        } else { ballot = nil }
        _ = try command.apply(currentPoll: poll, currentBallot: ballot, actorID: actorID, now: now)
    }
}
