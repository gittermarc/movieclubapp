import Foundation

extension MovieNightLocalPersistence {
    nonisolated struct FinalizationReceipt: Sendable {
        let record: MovieNightPollFinalizationRecord
        let snapshot: Snapshot
    }

    /// Save the deliberate stable intent before the first claim or domain write.
    func commitFinalizationIntent(_ original: MovieNightPollFinalizationPlan,
        activationID: UUID, profileActivationID: UUID,
        permit: MovieNightCompletionPermit) throws -> FinalizationReceipt {
        try permit.whileValid {
            let plan = try canonicalFinalization(original)
            var snapshot = try loadConfirmed()
            try checkFinalizationSource(plan, in: snapshot)
            let current = snapshot.pollsByGroup[plan.groupID]?.first { $0.id == plan.pollID }
            let currentPlan = try current?.finalizationPlan()
            // A confirmed remote winner can be recovered even on the device
            // holding another, never-claimed choice. Its losing intent remains
            // audit history; an already accepted competing claim stays locked.
            if currentPlan == plan {
                for index in snapshot.pollFinalizations.indices {
                    let record = snapshot.pollFinalizations[index]
                    guard record.groupID == plan.groupID, record.pollID == plan.pollID,
                          !record.isRetired, record.plan != plan else { continue }
                    guard record.phase == .intent else { throw MovieNightPollError.conflict }
                    snapshot.pollFinalizations[index].isRetired = true
                }
                if let current, let index = snapshot.pollFinalizations.firstIndex(where: {
                    $0.groupID == plan.groupID && $0.id == plan.operationID && $0.isRetired
                }) {
                    guard snapshot.pollFinalizations[index].plan == plan,
                          snapshot.pollFinalizations[index].phase == .intent else {
                        throw MovieNightPollError.conflict
                    }
                    // Retiring a local choice forbids another claim attempt.
                    // It cannot erase an already authoritative server claim
                    // later read under a new, currently permitted consumer.
                    snapshot.pollFinalizations[index].isRetired = false
                    snapshot.pollFinalizations[index].phase = .claimed
                    snapshot.pollFinalizations[index].poll = current
                    try snapshot.pollFinalizations[index].validate()
                    try writeVerified(snapshot)
                    return .init(record: snapshot.pollFinalizations[index], snapshot: snapshot)
                }
            }
            if let record = try finalizationRecord(plan, in: snapshot) {
                return .init(record: record, snapshot: snapshot)
            }
            guard current == plan.baseline || currentPlan == plan else {
                throw MovieNightPollError.conflict
            }
            if let event = snapshot.eventsByGroup[plan.groupID]?.first(where: { $0.id == plan.resultEvent.id }) {
                if plan.isFilm {
                    if currentPlan != plan { try plan.validateTargetBaseline(event) }
                } else {
                    guard currentPlan == plan, event == plan.resultEvent else { throw MovieNightPollError.conflict }
                }
            } else if plan.isFilm, currentPlan != plan {
                throw MovieNightPollError.conflict
            }
            let record = MovieNightPollFinalizationRecord(plan: plan, activationID: activationID,
                profileActivationID: profileActivationID, phase: .intent, poll: nil,
                cloudPending: false)
            snapshot.pollFinalizations.append(record)
            try writeVerified(snapshot)
            return .init(record: record, snapshot: snapshot)
        }
    }

    /// For live groups `poll` is the exact successful/read-back cloud claim.
    /// Injected local stores use the same serialized disk compare-and-claim.
    func acceptFinalizationClaim(_ original: MovieNightPollFinalizationPlan,
        poll: MovieNightPoll, permit: MovieNightCompletionPermit,
        requireFuture: Bool = false, now: Date = .now) throws -> FinalizationReceipt {
        try permit.whileValid {
            let plan = try canonicalFinalization(original)
            let poll = try MovieNightPollCanonical.value(poll)
            var snapshot = try loadConfirmed()
            try checkFinalizationSource(plan, in: snapshot)
            guard let index = try finalizationIndex(plan, in: snapshot),
                  try poll.finalizationPlan() == plan else { throw MovieNightPollError.conflict }
            let current = snapshot.pollsByGroup[plan.groupID]?.first { $0.id == plan.pollID }
            let currentPlan = try current?.finalizationPlan()
            if requireFuture, snapshot.pollFinalizations[index].phase == .intent {
                if let decision = plan.filmDecision {
                    guard let event = snapshot.eventsByGroup[plan.groupID]?.first(where: { $0.id == plan.resultEvent.id }) else { throw MovieNightPollError.conflict }
                    try plan.validateTargetBaseline(event)
                    let candidates = try MovieNightFilmPollCandidates(groupID: plan.groupID,
                        frozenCounts: decision.evaluation.options, eligibleRefs: decision.eligibleMovieRefs)
                    let ballots = (snapshot.pollBallotsByGroup[plan.groupID] ?? []).filter { $0.pollID == plan.pollID }
                    let actual = try MovieNightFilmPollEvaluation.project(poll: plan.baseline, ballots: ballots,
                        currentMemberIDs: Set(plan.memberIDs), ownMemberID: plan.actorID, candidates: candidates)
                    guard actual == decision.evaluation else { throw MovieNightPollError.conflict }
                } else if currentPlan == nil {
                    guard plan.matchesReviewedDateVotes(snapshot.pollBallotsByGroup[plan.groupID] ?? []) else {
                        throw MovieNightPollError.conflict
                    }
                    guard plan.resultEvent.proposedStart > now else {
                        throw MovieNightPollError.invalidInput("Dieser Termin liegt inzwischen in der Vergangenheit. Bitte prüfe eine andere Option.")
                    }
                }
            }
            guard current == plan.baseline || currentPlan == plan else {
                throw MovieNightPollError.conflict
            }
            if snapshot.pollFinalizations[index].phase > .claimed {
                return .init(record: snapshot.pollFinalizations[index], snapshot: snapshot)
            }
            if let prior = snapshot.pollFinalizations[index].poll,
               let attempt = try prior.finalizationDeliveryAttemptID(),
               try poll.finalizationDeliveryAttemptID() != attempt { throw MovieNightPollError.conflict }
            if let prior = snapshot.pollFinalizations[index].poll {
                let previousApplications = try prior.filmApplications()
                guard try poll.filmApplications().starts(with: previousApplications) else { throw MovieNightPollError.conflict }
            }
            snapshot.pollFinalizations[index].phase = .claimed
            snapshot.pollFinalizations[index].poll = poll
            if let pending = snapshot.pollFinalizations[index].pendingFilmApplication,
               try poll.filmApplications().last == pending {
                snapshot.pollFinalizations[index].pendingFilmApplication = nil
            }
            replaceFinalizationPoll(poll, in: &snapshot)
            try writeVerified(snapshot)
            return .init(record: snapshot.pollFinalizations[index], snapshot: snapshot)
        }
    }

    /// One actor turn creates only the reserved absent event, or verifies the
    /// exact original event. A replay cannot undo edits, completion or deletion.
    func commitFinalizationEvent(_ original: MovieNightPollFinalizationPlan,
        cloudPending: Bool, permit: MovieNightCompletionPermit) throws -> FinalizationReceipt {
        try permit.whileValid {
            let plan = try canonicalFinalization(original)
            var snapshot = try loadConfirmed()
            try checkFinalizationSource(plan, in: snapshot)
            guard let index = try finalizationIndex(plan, in: snapshot),
                  snapshot.pollFinalizations[index].phase >= .claimed,
                  !snapshot.pollFinalizations[index].targetRemoved,
                  let poll = snapshot.pollsByGroup[plan.groupID]?.first(where: { $0.id == plan.pollID }),
                  try poll.finalizationPlan() == plan else { throw MovieNightPollError.conflict }
            var events = snapshot.eventsByGroup[plan.groupID] ?? []
            if plan.isFilm {
                return try commitFilmFinalizationEvent(plan, index: index, snapshot: snapshot,
                    cloudPending: cloudPending)
            }
            if let existing = events.first(where: { $0.id == plan.resultEvent.id }) {
                guard existing == plan.resultEvent else { throw MovieNightPollError.conflict }
            } else {
                guard snapshot.pollFinalizations[index].phase < .eventCommitted,
                      !(snapshot.responsesByGroup[plan.groupID] ?? []).contains(where: { $0.eventId == plan.resultEvent.id }),
                      !snapshot.planningRecords.contains(where: { $0.groupID == plan.groupID && $0.eventID == plan.resultEvent.id }) else {
                    throw MovieNightPollError.conflict
                }
                events.append(plan.resultEvent)
                snapshot.eventsByGroup[plan.groupID] = events
            }
            if snapshot.pollFinalizations[index].phase < .eventCommitted {
                snapshot.pollFinalizations[index].phase = .eventCommitted
                snapshot.pollFinalizations[index].cloudPending = cloudPending
            }
            try writeVerified(snapshot)
            return .init(record: snapshot.pollFinalizations[index], snapshot: snapshot)
        }
    }

    func finishFinalization(_ original: MovieNightPollFinalizationPlan,
        poll: MovieNightPoll, permit: MovieNightCompletionPermit) throws -> FinalizationReceipt {
        try permit.whileValid {
            let plan = try canonicalFinalization(original)
            let poll = try MovieNightPollCanonical.value(poll)
            var snapshot = try loadConfirmed()
            try checkFinalizationSource(plan, in: snapshot)
            guard let index = try finalizationIndex(plan, in: snapshot),
                  snapshot.pollFinalizations[index].phase >= .eventCommitted,
                  snapshot.pollFinalizations[index].pendingFilmApplication == nil,
                  (!snapshot.pollFinalizations[index].targetRemoved || plan.isFilm),
                  try poll.status() == .resolved, try poll.finalizationPlan() == plan,
                  let current = snapshot.pollsByGroup[plan.groupID]?.first(where: { $0.id == plan.pollID }),
                  try current.finalizationPlan() == plan,
                  (plan.isFilm || snapshot.eventsByGroup[plan.groupID]?.first(where: { $0.id == plan.resultEvent.id }) == plan.resultEvent) else {
                throw MovieNightPollError.conflict
            }
            let previousApplications = try current.filmApplications()
            guard try poll.filmApplications().starts(with: previousApplications) else { throw MovieNightPollError.conflict }
            if let attempt = try current.finalizationDeliveryAttemptID() {
                guard try poll.finalizationDeliveryAttemptID() == attempt else { throw MovieNightPollError.conflict }
            }
            snapshot.pollFinalizations[index].phase = .resolved
            snapshot.pollFinalizations[index].poll = poll
            replaceFinalizationPoll(poll, in: &snapshot)
            try writeVerified(snapshot)
            return .init(record: snapshot.pollFinalizations[index], snapshot: snapshot)
        }
    }

    func acknowledgeFinalizationEvent(groupID: String, operationID: UUID) throws -> FinalizationReceipt? {
        var snapshot = try loadConfirmed()
        guard let index = snapshot.pollFinalizations.firstIndex(where: { $0.groupID == groupID && $0.id == operationID }),
              snapshot.pollFinalizations[index].phase >= .eventCommitted,
              snapshot.pollFinalizations[index].pendingFilmApplication == nil else { return nil }
        snapshot.pollFinalizations[index].cloudPending = false
        try writeVerified(snapshot)
        return .init(record: snapshot.pollFinalizations[index], snapshot: snapshot)
    }

    /// Called only after an original-context current cloud read proves that no
    /// claim exists. Keeping the retired identity prevents a delayed old retry.
    func retireFinalizationIntent(_ original: MovieNightPollFinalizationPlan,
        permit: MovieNightCompletionPermit) throws -> FinalizationReceipt {
        try permit.whileValid {
            let plan = try canonicalFinalization(original)
            var snapshot = try loadConfirmed()
            try checkFinalizationSource(plan, in: snapshot)
            guard let index = snapshot.pollFinalizations.firstIndex(where: {
                $0.groupID == plan.groupID && $0.id == plan.operationID
            }), snapshot.pollFinalizations[index].plan == plan,
                snapshot.pollFinalizations[index].phase == .intent,
                let current = snapshot.pollsByGroup[plan.groupID]?.first(where: { $0.id == plan.pollID }),
                try current.status() == .open,
                (plan.isFilm || !(snapshot.eventsByGroup[plan.groupID] ?? []).contains(where: { $0.id == plan.resultEvent.id })) else {
                throw MovieNightPollError.conflict
            }
            snapshot.pollFinalizations[index].isRetired = true
            try writeVerified(snapshot)
            return .init(record: snapshot.pollFinalizations[index], snapshot: snapshot)
        }
    }

    func canonicalFinalization(_ original: MovieNightPollFinalizationPlan) throws -> MovieNightPollFinalizationPlan {
        let plan = try decoder.decode(MovieNightPollFinalizationPlan.self, from: encoder.encode(original))
        try plan.validate()
        return plan
    }

    private func finalizationRecord(_ plan: MovieNightPollFinalizationPlan,
        in snapshot: Snapshot) throws -> MovieNightPollFinalizationRecord? {
        guard let index = try finalizationIndex(plan, in: snapshot) else { return nil }
        return snapshot.pollFinalizations[index]
    }

    func finalizationIndex(_ plan: MovieNightPollFinalizationPlan, in snapshot: Snapshot) throws -> Int? {
        if let other = snapshot.pollFinalizations.first(where: { !$0.isRetired && $0.groupID == plan.groupID && $0.pollID == plan.pollID }),
           other.plan != plan { throw MovieNightPollError.conflict }
        guard let index = snapshot.pollFinalizations.firstIndex(where: { $0.groupID == plan.groupID && $0.id == plan.operationID }) else { return nil }
        guard snapshot.pollFinalizations[index].plan == plan,
              !snapshot.pollFinalizations[index].isRetired else { throw MovieNightPollError.conflict }
        try snapshot.pollFinalizations[index].validate()
        return index
    }

    func checkFinalizationSource(_ plan: MovieNightPollFinalizationPlan, in snapshot: Snapshot) throws {
        let name = MovieNightPollIdentity.pollRecordName(groupID: plan.groupID, pollID: plan.pollID)
        guard !snapshot.pollRemovedKeys.contains(name),
              !snapshot.pollIssues.contains(where: { $0.blocks(groupID: plan.groupID, pollID: plan.pollID) }),
              !snapshot.pollCloudOpaqueRecords.contains(where: { $0.groupID == plan.groupID && $0.recordName == name }) else {
            throw MovieNightPollError.conflict
        }
    }

    func replaceFinalizationPoll(_ poll: MovieNightPoll, in snapshot: inout Snapshot) {
        var list = snapshot.pollsByGroup[poll.groupId] ?? []
        list.removeAll { $0.id == poll.id }
        list.append(poll)
        snapshot.pollsByGroup[poll.groupId] = list
    }
}
