import Foundation

extension MovieNightReminderProcessOwner {
    /// Preflight can run for an unselected group. Only the post-refresh stage
    /// requires the actual current profile and authoritative current sources.
    func openingCheck(_ context: MovieNightReminderOpeningContext,
                      requireCurrentTarget: Bool = false) -> MovieNightReminderOpeningCheck {
        guard allowsRuntime() else {
            return .temporarilyUnavailable("Persönliche Erinnerungen sind derzeit nicht verfügbar.")
        }
        guard nights.localPersistenceError == nil else {
            return .temporarilyUnavailable("Die Filmabende konnten lokal noch nicht gelesen werden. Bitte versuche es erneut.")
        }
        guard nights.isLoaded else { return .waitingForLocalStore }
        do {
            let choices = try preferences.snapshot()
            let stored = MovieNightReminderOpeningVerifier.persisted(context,
                choices: choices, receipts: try openingReceipts.snapshot())
            guard stored == .ready else { return stored }
            // A failed suspension write cannot be treated as a successfully
            // recorded account boundary. Retrying that write needs no group
            // activation and remains the existing process owner's work.
            if accountSuspensionNeedsWrite {
                return .temporarilyUnavailable("Der Gruppenzugriff muss nach dem Kontowechsel zuerst erneut bestätigt werden.")
            }
            if accessIsLost(context.payload.groupID) || terminalSources[context.payload.key] != nil {
                return .obsolete(MovieNightReminderOpeningVerifier.obsoleteMessage)
            }
            if let cached = cachedOpeningContradiction(context) { return cached }
            guard requireCurrentTarget else { return .ready }
            // A failed durable checkpoint can leave valid read bases in memory.
            // Those bases cannot authorize navigation until the failed source
            // has been read and checkpointed successfully again.
            guard !failedGroups.contains(context.payload.groupID) else {
                return .temporarilyUnavailable("Die aktuellen Filmabend- und Mitgliedsdaten konnten noch nicht sicher bestätigt werden. Bitte versuche es erneut.")
            }
            // A structurally and personally valid explicit tap may first use
            // the existing verified resolver/refresh to establish this proof.
            // Requiring it before activation would deadlock an unselected group
            // after an account suspension. Final navigation remains closed.
            let trust = try ledger.read()
            guard trust.permits(context.payload.key) else {
                return .temporarilyUnavailable("Der Gruppenzugriff muss nach dem Kontowechsel zuerst erneut bestätigt werden.")
            }
            guard users.currentGroupId == context.payload.groupID,
                  movies.ratingWriteContext.groupId == context.payload.groupID,
                  users.selectedUser?.id == context.payload.recipientID else {
                return .profileRequired("Diese Erinnerung gehört zu einem anderen Profil. Wähle das passende Profil in der Gruppe und öffne die Erinnerung danach erneut.")
            }
            guard let choice = choices.first(where: { $0.key == context.payload.key }),
                  let source = currentSource(choice) else {
                return .temporarilyUnavailable("Die aktuellen Filmabend- und Mitgliedsdaten sind noch nicht bestätigt. Bitte versuche es erneut.")
            }
            let facts: MovieNightReminderSourceFacts
            switch source {
            case .available(let value): facts = value
            case .unresolved(.missingFacts), .removed, .membershipLost, .groupAccessLost:
                return .obsolete(MovieNightReminderOpeningVerifier.obsoleteMessage)
            case .unresolved, .confirmedCheckpoint:
                return .temporarilyUnavailable("Die aktuellen Filmabend- und Mitgliedsdaten sind noch nicht bestätigt. Bitte versuche es erneut.")
            }
            return MovieNightReminderOpeningVerifier.target(context,
                events: nights.eventsByGroup[context.payload.groupID] ?? [], responses: facts.responses,
                memberIDs: facts.memberIDs, selectedMemberID: users.selectedUser?.id,
                groupID: users.currentGroupId)
        } catch {
            return .temporarilyUnavailable("Die persönliche Erinnerung konnte nicht sicher geprüft werden. Bitte versuche es erneut.")
        }
    }

    /// A different visible group/profile does not revoke an explicitly saved
    /// wish. The original recipient and group are already named by the codec.
    func permitsReminderPresentation(_ context: MovieNightReminderOpeningContext) -> Bool {
        guard openingCheck(context) == .ready else { return false }
        do {
            let trust = try ledger.read()
            guard trust.permits(context.payload.key), !failedGroups.contains(context.payload.groupID),
                  let choice = try preferences.snapshot().first(where: { $0.key == context.payload.key }),
                  let proof = trust.checkpoints.first(where: { $0.key == choice.key && $0.choiceID == choice.choiceID }),
                  proof.evidence == choice.evidence,
                  proof.routeSignature == routingSourceSignature(groupID: context.payload.groupID)
            else { return false }
            return true
        } catch { return false }
    }

    private func cachedOpeningContradiction(_ context: MovieNightReminderOpeningContext) -> MovieNightReminderOpeningCheck? {
        let payload = context.payload
        let matches = (nights.eventsByGroup[payload.groupID] ?? []).filter { $0.id == payload.eventID }
        guard matches.count <= 1 else { return .obsolete(MovieNightReminderOpeningVerifier.obsoleteMessage) }
        // Cache absence is unknown before the real group refresh. An actual
        // contradictory cached event is already enough to reject a stale tap.
        guard let event = matches.first else { return nil }
        guard event.groupId == payload.groupID, event.completionPayload == nil,
              event.status != .cancelled, event.planningIssue == nil, event.schedulingIssue == nil,
              (try? event.termIdentity()) == payload.term else {
            return .obsolete(MovieNightReminderOpeningVerifier.obsoleteMessage)
        }
        let responses = nights.responsesByGroup[payload.groupID] ?? []
        let own = responses.filter { $0.eventId == event.id && $0.userId == payload.recipientID }
            .max { MovieNightEffectiveResponses.prefers(
                MovieNightEffectiveResponses.project(event: event, response: $1), at: $1.respondedAt,
                over: MovieNightEffectiveResponses.project(event: event, response: $0), at: $0.respondedAt) }
        let answer = MovieNightEffectiveResponses.project(event: event, response: own)
        if answer.validity == .current && answer.decision == .declined {
            return .obsolete(MovieNightReminderOpeningVerifier.obsoleteMessage)
        }
        return nil
    }
}
