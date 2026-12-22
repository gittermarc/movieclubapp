import Foundation

extension MovieNightPollCreateModel {
    func browse(_ target: MovieNightPollDay) {
        guard canEditCalendar, timeSession == nil else { return }
        month = target
    }

    /// A day with several starts takes the user to the actual choices.
    @discardableResult
    func tap(_ day: MovieNightPollDay) -> UUID? {
        guard canEditCalendar, timeSession == nil, day >= today else { return nil }
        let matches = draft.options.filter { $0.day == day }
        if let first = matches.first {
            if matches.count > 1 { return first.id }
            remove(first.id)
        } else {
            apply(.add(day), proposal: .init(target: .new(day, shared: draft.sharedTime), time: draft.sharedTime))
        }
        return nil
    }

    func remove(_ id: UUID) {
        edit { $0.removeOption(id: id) }
    }

    func setSharedTime(_ time: MovieNightPollStartTime) {
        guard canEditCalendar, timeSession == nil else { return }
        apply(.shared(time), proposal: .init(target: .shared, time: time))
    }

    func openSharedTime() {
        guard canEditCalendar, timeSession == nil else { return }
        timeSession = .init(target: .shared, time: draft.sharedTime)
    }

    func openTime(_ id: UUID) {
        guard canEditCalendar, timeSession == nil,
              let option = draft.options.first(where: { $0.id == id }) else { return }
        timeSession = .init(target: .existing(option), time: option.time)
    }

    func correct(_ day: MovieNightPollDay) {
        guard canEditCalendar, timeSession == nil, correction?.issue?.day == day else { return }
        timeSession = correction
    }

    func cancelTime() { timeSession = nil }

    func updateTime(_ value: MovieNightPollStartTime) {
        guard canEditCalendar else { return }
        timeSession?.setTime(value)
    }

    func choose(_ occurrence: MovieNightPollTimeOccurrence, for issue: MovieNightPollDayIssue) {
        guard canEditCalendar else { return }
        timeSession?.choose(occurrence, for: issue)
    }

    func useSharedTime() {
        guard canEditCalendar, var proposal = timeSession, case .existing(let option) = proposal.target,
              !option.isShared else { return }
        proposal.setTime(draft.sharedTime)
        apply(.change(option.id, draft.sharedTime, useShared: true), proposal: proposal)
    }

    func commitTime(adding: Bool = false) {
        guard canEditCalendar, let proposal = timeSession else { return }
        apply(proposal.change(adding: adding), proposal: proposal)
    }

    private func apply(_ change: MovieNightPollTimeChange, proposal: MovieNightPollTimeSession) {
        var next = draft
        do {
            try next.apply(change, now: now(), occurrences: proposal.occurrences)
            timeSession = nil
            edit { $0 = next }
        } catch let issue as MovieNightPollDayIssue {
            var pending = proposal
            pending.issue = issue
            if timeSession != nil {
                timeSession = pending
            } else {
                correction = pending
                month = issue.day
            }
        } catch {
            // Unknown inputs (e.g. a stale option ID) must not apply a partial change.
            reportFailure(error.localizedDescription)
        }
    }
}
