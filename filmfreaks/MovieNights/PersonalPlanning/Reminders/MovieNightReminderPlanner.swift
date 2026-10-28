import Foundation

nonisolated struct MovieNightReminderOutcome: Equatable, Sendable {
    let key: MovieNightReminderKey
    let choiceID: UUID
    let generation: UInt64
    let state: MovieNightReminderState
    let deferredByCapacity: Bool
}

nonisolated struct MovieNightReminderPlan: Equatable, Sendable {
    let choices: [MovieNightReminderChoice]
    let requests: [MovieNightReminderRequest]
    let outcomes: [MovieNightReminderOutcome]
}

/// Pure value transition. The owner must persist returned choices BEFORE using
/// requests in a future OS adapter. This planner cannot read or write anything.
nonisolated struct MovieNightReminderPlanner: Sendable {
    static let desiredPendingLimit = 32
    let now: Date

    func plan(choices: [MovieNightReminderChoice],
              sources: [MovieNightReminderKey: MovieNightReminderSource],
              nonOwnedPendingCount: Int = 0) throws -> MovieNightReminderPlan {
        guard now.timeIntervalSinceReferenceDate.isFinite,
              Set(choices.map(\.key)).count == choices.count else {
            throw MovieNightReminderValueError.invalid
        }
        var updated: [MovieNightReminderChoice] = []
        var candidates: [MovieNightReminderRequest] = []
        var transientStates: [MovieNightReminderKey: MovieNightReminderState] = [:]
        for var choice in choices.sorted(by: { $0.key.sortKey < $1.key.sortKey }) {
            try choice.validate()
            if choice.endReason == nil, choice.evidence != nil,
               case .unresolved(let state) = sources[choice.key] ?? .unresolved(.notLoaded),
               state == .notLoaded || state == .partial || state == .temporary {
                // Waiting for an existing read is no new scheduling fact. Keep
                // the durable identity, but publish no OS request while unknown.
                transientStates[choice.key] = state
                updated.append(choice)
                continue
            }
            if choice.endReason == nil {
                let evidence = evaluate(choice, source: sources[choice.key] ?? .unresolved(.notLoaded))
                if choice.evidence != evidence {
                    if !isOnlyClockProgress(from: choice.evidence, to: evidence) {
                        guard choice.generation < UInt64.max else { throw MovieNightReminderValueError.generationExhausted }
                        choice.generation += 1
                    }
                    choice.evidence = evidence
                }
                if evidence.state.isTerminal { choice.endReason = evidence.state }
            }
            if choice.endReason == nil, let evidence = choice.evidence,
               evidence.state == .ready, let term = evidence.term, let message = evidence.message,
               let duration = choice.leadTime.duration {
                let payload = MovieNightReminderPayload(groupID: choice.key.groupID,
                    eventID: choice.key.eventID, recipientID: choice.key.memberID,
                    choiceID: choice.choiceID, scheduleGeneration: choice.generation, term: term)
                candidates.append(MovieNightReminderRequest(payload: payload,
                    fireDate: term.date.addingTimeInterval(-duration), message: message))
            }
            updated.append(choice)
        }
        candidates.sort {
            if $0.fireDate != $1.fireDate { return $0.fireDate < $1.fireDate }
            if $0.payload.key != $1.payload.key { return $0.payload.key.sortKey < $1.payload.key.sortKey }
            return $0.id < $1.id
        }
        // A conservative APP budget, not an asserted platform quota. Unrelated
        // pending requests consume room and are never returned for cancellation.
        let available = Self.desiredPendingLimit - min(Self.desiredPendingLimit, max(0, nonOwnedPendingCount))
        let requests = Array(candidates.prefix(available))
        let selected = Set(requests.map { $0.payload.key })
        let outcomes = updated.map { choice in
            let state = transientStates[choice.key] ?? choice.endReason ?? choice.evidence?.state ?? .notLoaded
            return MovieNightReminderOutcome(key: choice.key, choiceID: choice.choiceID,
                generation: choice.generation, state: state,
                deferredByCapacity: state == .ready && !selected.contains(choice.key))
        }
        return MovieNightReminderPlan(choices: updated, requests: requests, outcomes: outcomes)
    }

    private func evaluate(_ choice: MovieNightReminderChoice,
                          source: MovieNightReminderSource) -> MovieNightReminderEvidence {
        switch source {
        case .unresolved(let state): return checkpoint(state.isUnresolved ? state : .missingFacts)
        case .removed: return checkpoint(.removed)
        case .membershipLost: return checkpoint(.membershipLost)
        case .groupAccessLost: return checkpoint(.groupAccessLost)
        case .available(let facts): return evaluate(choice, facts: facts)
        case .confirmedCheckpoint(let evidence):
            guard (try? evidence.validate(key: choice.key)) != nil else { return checkpoint(.missingFacts) }
            guard let term = evidence.term else { return evidence }
            if evidence.state == .ready || evidence.state == .leadElapsed || evidence.state == .startPassed {
                if term.date <= now { return checkpoint(.startPassed, term: term, message: evidence.message) }
                guard let duration = choice.leadTime.duration else { return checkpoint(.disabled) }
                return checkpoint(term.date.addingTimeInterval(-duration) > now ? .ready : .leadElapsed,
                    term: term, message: evidence.message)
            }
            return evidence
        }
    }

    private func evaluate(_ choice: MovieNightReminderChoice,
                          facts: MovieNightReminderSourceFacts) -> MovieNightReminderEvidence {
        let event = facts.event
        guard event.groupId == choice.key.groupID, event.id == choice.key.eventID else { return checkpoint(.missingFacts) }
        guard facts.memberIDs.contains(choice.key.memberID) else { return checkpoint(.membershipLost) }
        if let payload = event.completionPayload {
            guard (try? payload.value(eventID: event.id, groupID: event.groupId)) != nil else {
                return checkpoint(.unreadableCompletion)
            }
            return checkpoint(.completed)
        }
        if event.status == .cancelled { return checkpoint(.cancelled) }
        guard event.planningIssue == nil, let term = try? event.termIdentity() else { return checkpoint(.unreadablePlanning) }
        guard event.schedulingIssue == nil else { return checkpoint(.unreadableScheduling) }
        let message = MovieNightReminderMessage(groupName: cleaned(facts.groupName) ?? choice.key.groupID,
            memberName: cleaned(facts.memberName) ?? choice.memberName,
            movieTitle: cleaned(event.suggestedMovie?.title), note: cleaned(event.note))
        // Use the exact shared precedence: matching-term response outranks even
        // a newer stale-term answer. A different member never answers for us.
        let own = facts.responses.filter { $0.eventId == event.id && $0.userId == choice.key.memberID }
            .max { MovieNightEffectiveResponses.prefers(
                MovieNightEffectiveResponses.project(event: event, response: $1), at: $1.respondedAt,
                over: MovieNightEffectiveResponses.project(event: event, response: $0), at: $0.respondedAt) }
        let answer = MovieNightEffectiveResponses.project(event: event, response: own)
        if answer.validity == .current && answer.decision == .declined {
            return checkpoint(.declined, term: term, message: message)
        }
        guard MovieNightEffectiveResponses.status(event: event, responses: facts.responses,
            members: facts.memberIDs) == .scheduled else { return checkpoint(.proposal, term: term, message: message) }
        guard term.date > now else { return checkpoint(.startPassed, term: term, message: message) }
        guard let duration = choice.leadTime.duration else { return checkpoint(.disabled) }
        let fire = term.date.addingTimeInterval(-duration)
        return checkpoint(fire > now ? .ready : .leadElapsed, term: term, message: message)
    }

    private func checkpoint(_ state: MovieNightReminderState, term: MovieNightTermIdentity? = nil,
                            message: MovieNightReminderMessage? = nil) -> MovieNightReminderEvidence {
        MovieNightReminderEvidence(state: state, term: term, message: message)
    }

    private func isOnlyClockProgress(from previous: MovieNightReminderEvidence?,
                                     to next: MovieNightReminderEvidence) -> Bool {
        guard let previous, previous.term == next.term, previous.message == next.message else { return false }
        let ranks: [MovieNightReminderState: Int] = [.ready: 0, .leadElapsed: 1, .startPassed: 2]
        guard let oldRank = ranks[previous.state], let newRank = ranks[next.state] else { return false }
        return newRank >= oldRank
    }

    private func cleaned(_ value: String?) -> String? {
        guard let value else { return nil }
        let result = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return result.isEmpty ? nil : result
    }
}
