import Foundation

extension MovieNightReminderProcessOwner {
    /// Capture every confirmed source transition synchronously. A coalesced OS
    /// job may run after a group switch, when its original domain basis is gone.
    /// Pause, shift and missing-source proofs must already have displaced the
    /// old ready checkpoint at that point, just like permanent end facts.
    func checkpointCurrentSources() {
        do {
            let choices = try preferences.snapshot()
            var projected: [MovieNightReminderKey: MovieNightReminderSource] = [:]
            for choice in choices where choice.endReason == nil {
                guard !failedGroups.contains(choice.key.groupID),
                      let source = currentSource(choice) else { continue }
                projected[choice.key] = source
            }
            try commitSourceCheckpoints(choices: choices, projected: projected)
        } catch { blockUnconfirmedCapture(error) }
    }

    func latch(where matches: (MovieNightReminderKey) -> Bool, source: MovieNightReminderSource) {
        do {
            let choices = try preferences.snapshot()
            for choice in choices where choice.endReason == nil && matches(choice.key) {
                terminalSources[choice.key] = source
            }
            try commitSourceCheckpoints(choices: choices, projected: [:])
        } catch { blockUnconfirmedCapture(error) }
    }

    private func commitSourceCheckpoints(choices: [MovieNightReminderChoice],
        projected: [MovieNightReminderKey: MovieNightReminderSource]) throws {
        guard !projected.isEmpty || !terminalSources.isEmpty else { return }
        var sources = projected
        for (key, source) in terminalSources { sources[key] = source }
        for choice in choices where sources[choice.key] == nil {
            if let evidence = choice.evidence { sources[choice.key] = .confirmedCheckpoint(evidence) }
        }
        let affected = Set(projected.keys).union(terminalSources.keys)
        let plan = try preferences.reconcileConfirmed(sources: sources, now: now())
        try ledger.update { value in
            for choice in plan.choices where affected.contains(choice.key) {
                value.checkpoints.removeAll { $0.key == choice.key }
                guard choice.endReason == nil, let source = projected[choice.key],
                      case .available = source, let evidence = choice.evidence else { continue }
                value.checkpoints.append(.init(key: choice.key, choiceID: choice.choiceID, evidence: evidence,
                    routeSignature: routingSourceSignature(groupID: choice.key.groupID)))
                if accessIsConfirmed(choice.key.groupID), !value.validatedKeys.contains(choice.key) {
                    value.validatedKeys.append(choice.key)
                }
            }
        }
        terminalSources.removeAll()
    }

    private func blockUnconfirmedCapture(_ error: any Error) {
        sourceIssue = error.localizedDescription
        guard let group = movies.ratingWriteContext.groupId else { return }
        failedNightGroups.insert(group)
        // An unavailable/corrupt ledger refuses this write too. Its read error
        // remains a hard block; no replacement file or empty snapshot is made.
        try? ledger.update { $0.checkpoints.removeAll { $0.key.groupID == group } }
    }
}
