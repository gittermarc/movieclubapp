import Foundation

extension MovieNightStore {
    /// Capture the displayed baseline and operation ID before requesting access.
    /// Retries pass the exact same change through the existing durable pipeline.
    func establish(_ change: MovieNightEventChange,
                   authority: MovieNightPlanningAuthority) async -> MovieNightPlanningOutcome {
        guard change.scheduling == .establish, isPureScheduling(change) else {
            return .conflict(MovieNightPlanningError.conflict.localizedDescription)
        }
        return await apply(change, authority: authority)
    }

    func release(_ change: MovieNightEventChange,
                 authority: MovieNightPlanningAuthority) async -> MovieNightPlanningOutcome {
        guard case .release? = change.scheduling, isPureScheduling(change) else {
            return .conflict(MovieNightPlanningError.conflict.localizedDescription)
        }
        return await apply(change, authority: authority)
    }

    /// Releasing only removes the explicit fact. Its automatic result is the
    /// same central rule used by every read surface, over effective answers.
    func automaticStatusAfterRelease(for event: MovieNightEvent, members: Set<UUID>) -> MovieNightEvent.Status {
        let counts = MovieNightEffectiveResponses.counts(event: event,
            responses: responses(for: event.groupId, eventId: event.id), members: members)
        return MovieNightEffectiveResponses.automaticStatus(accepted: counts.accepted, members: members.count)
    }

    private func isPureScheduling(_ change: MovieNightEventChange) -> Bool {
        change.proposedStart == nil && change.status == nil
            && change.note == .unchanged && change.suggestedMovie == .unchanged
    }
}
