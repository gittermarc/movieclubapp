import Foundation

extension MovieNightReminderProcessOwner {
    /// Inspect only explicitly saved personal keys once the existing local
    /// snapshot has loaded. A concrete conflicting cache value can invalidate a
    /// prior signature; absence never proves deletion or membership loss.
    func checkInitialCacheContradictions() throws {
        guard !didCheckInitialReminderCache, nights.isLoaded,
              nights.localPersistenceError == nil else { return }
        let trust = try ledger.read()
        let choices = Dictionary(uniqueKeysWithValues: try preferences.snapshot().map { ($0.key, $0) })
        var invalidKeys: Set<MovieNightReminderKey> = []
        for checkpoint in trust.checkpoints {
            guard let choice = choices[checkpoint.key], choice.choiceID == checkpoint.choiceID,
                  choice.endReason == nil else { continue }
            let matches = (nights.eventsByGroup[checkpoint.key.groupID] ?? []).filter {
                $0.id == checkpoint.key.eventID && $0.groupId == checkpoint.key.groupID
            }
            guard matches.count == 1, let event = matches.first else { continue }
            if cacheContradicts(checkpoint, event: event) { invalidKeys.insert(checkpoint.key) }
        }
        if !invalidKeys.isEmpty {
            failedNightGroups.formUnion(invalidKeys.map(\.groupID))
            try ledger.update { value in
                value.checkpoints.removeAll { invalidKeys.contains($0.key) }
            }
        }
        didCheckInitialReminderCache = true
    }

    private func cacheContradicts(_ checkpoint: MovieNightReminderSourceCheckpoint,
                                 event: MovieNightEvent) -> Bool {
        if event.completionPayload != nil || event.status == .cancelled { return true }
        if let term = checkpoint.evidence.term, (try? event.termIdentity()) != term { return true }
        if let message = checkpoint.evidence.message {
            if message.note != cleanedStartupText(event.note)
                || message.movieTitle != cleanedStartupText(event.suggestedMovie?.title) { return true }
        }
        let own = (nights.responsesByGroup[checkpoint.key.groupID] ?? []).filter {
            $0.eventId == event.id && $0.userId == checkpoint.key.memberID
        }.max {
            MovieNightEffectiveResponses.prefers(
                MovieNightEffectiveResponses.project(event: event, response: $1), at: $1.respondedAt,
                over: MovieNightEffectiveResponses.project(event: event, response: $0), at: $0.respondedAt)
        }
        let answer = MovieNightEffectiveResponses.project(event: event, response: own)
        return answer.validity == .current && answer.decision == .declined
            && checkpoint.evidence.state != .declined
    }

    private func cleanedStartupText(_ value: String?) -> String? {
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed?.isEmpty == false ? trimmed : nil
    }
}
