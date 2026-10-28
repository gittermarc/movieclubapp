import Foundation

/// Pure verification shared by tap and foreground admission. It cannot update
/// a choice, activate a group, choose a profile or reconstruct an event.
nonisolated enum MovieNightReminderOpeningVerifier {
    static let obsoleteMessage = "Diese persönliche Erinnerung ist überholt oder der Filmabend ist nicht mehr verfügbar."

    static func persisted(_ context: MovieNightReminderOpeningContext,
                          choices: [MovieNightReminderChoice],
                          receipts: [MovieNightReminderDeliveryReceipt]) -> MovieNightReminderOpeningCheck {
        let payload = context.payload
        let matches = choices.filter { $0.key == payload.key }
        guard matches.count == 1, let choice = matches.first,
              (try? choice.validate()) != nil,
              choice.endReason == nil, choice.leadTime != .off,
              choice.choiceID == payload.choiceID, choice.generation == payload.scheduleGeneration,
              choice.evidence?.term == payload.term,
              let state = choice.evidence?.state, isTimeState(state),
              receipts.contains(where: {
                  $0.schemaVersion == 1 && $0.requestID == context.requestID
                      && $0.payload == payload && $0.confirmedAt.timeIntervalSinceReferenceDate.isFinite
              }) else { return .obsolete(obsoleteMessage) }
        return .ready
    }

    static func target(_ context: MovieNightReminderOpeningContext,
                       events: [MovieNightEvent], responses: [MovieNightResponse],
                       memberIDs: Set<UUID>, selectedMemberID: UUID?, groupID: String?) -> MovieNightReminderOpeningCheck {
        let payload = context.payload
        guard groupID == payload.groupID, selectedMemberID == payload.recipientID else {
            return .profileRequired("Diese Erinnerung gehört zu einem anderen Profil. Wähle in der Gruppe das zugehörige Profil und öffne die Erinnerung anschließend ausdrücklich erneut.")
        }
        guard memberIDs.contains(payload.recipientID) else { return .obsolete(obsoleteMessage) }
        let matches = events.filter { $0.id == payload.eventID }
        guard matches.count == 1, let event = matches.first,
              event.groupId == payload.groupID, event.completionPayload == nil,
              event.status != .cancelled, event.planningIssue == nil, event.schedulingIssue == nil,
              (try? event.termIdentity()) == payload.term,
              MovieNightEffectiveResponses.status(event: event, responses: responses, members: memberIDs) == .scheduled
        else { return .obsolete(obsoleteMessage) }
        let own = responses.filter { $0.eventId == event.id && $0.userId == payload.recipientID }
            .max { MovieNightEffectiveResponses.prefers(
                MovieNightEffectiveResponses.project(event: event, response: $1), at: $1.respondedAt,
                over: MovieNightEffectiveResponses.project(event: event, response: $0), at: $0.respondedAt) }
        let answer = MovieNightEffectiveResponses.project(event: event, response: own)
        guard answer.validity != .current || answer.decision != .declined else { return .obsolete(obsoleteMessage) }
        // No future-time requirement: a begun, still scheduled, unchanged night
        // may be read. This creates neither attendance nor a completion.
        return .ready
    }

    static func isTimeState(_ state: MovieNightReminderState) -> Bool {
        state == .ready || state == .leadElapsed || state == .startPassed
    }
}
