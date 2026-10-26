import Foundation

nonisolated enum MovieNightOptionalChange<Value: Codable & Hashable & Sendable>: Codable, Hashable, Sendable {
    case unchanged
    case set(Value)
    case remove

    func applying(to value: Value?) -> Value? {
        switch self {
        case .unchanged: return value
        case .set(let next): return next
        case .remove: return nil
        }
    }
}

/// A user intent, not a replacement snapshot. Its operation ID is retained on retry.
nonisolated struct MovieNightEventChange: Codable, Hashable, Sendable {
    let schemaVersion: Int
    let operationID: UUID
    let baseline: MovieNightEvent
    let proposedStart: Date?
    let note: MovieNightOptionalChange<String>
    let suggestedMovie: MovieNightOptionalChange<MovieNightMovieRef>
    /// Existing cancel/reopen. Explicit scheduling has its own typed intent.
    let status: MovieNightEvent.Status?
    let scheduling: MovieNightSchedulingAction?
    let requestedAt: Date

    init(operationID: UUID = UUID(), baseline: MovieNightEvent, proposedStart: Date? = nil,
         note: MovieNightOptionalChange<String> = .unchanged,
         suggestedMovie: MovieNightOptionalChange<MovieNightMovieRef> = .unchanged,
         status: MovieNightEvent.Status? = nil, scheduling: MovieNightSchedulingAction? = nil,
         requestedAt: Date = .now) {
        schemaVersion = 1
        self.operationID = operationID
        self.baseline = baseline
        self.proposedStart = proposedStart
        self.note = note
        self.suggestedMovie = suggestedMovie
        self.status = status
        self.scheduling = scheduling
        self.requestedAt = requestedAt
    }

    func apply(to current: MovieNightEvent, actorID: UUID) throws -> MovieNightEvent {
        guard schemaVersion == 1, requestedAt.timeIntervalSince1970.isFinite else { throw MovieNightPlanningError.unreadable }
        guard current.proposerUserId == actorID else { throw MovieNightPlanningError.permissionDenied }
        guard current.completionPayload == nil else { throw MovieNightPlanningError.conflict }
        guard try Self.matches(current, baseline) else { throw MovieNightPlanningError.conflict }
        _ = try current.termIdentity()
        _ = try current.schedulingState()
        guard status != .scheduled else { throw MovieNightPlanningError.permissionDenied }
        if let scheduling {
            guard current.status != .cancelled, proposedStart == nil,
                  note == .unchanged, suggestedMovie == .unchanged, status == nil else {
                throw MovieNightPlanningError.conflict
            }
            var next = current
            switch scheduling {
            case .establish:
                guard !current.hasExplicitScheduling else { return current }
                next.status = .scheduled
                next.schedulingPayload = try schedulingPayload(kind: .established, event: next)
            case .release(let automaticStatus):
                guard automaticStatus != .cancelled else { throw MovieNightPlanningError.unreadable }
                guard current.hasExplicitScheduling else { return current }
                next.status = automaticStatus
                next.schedulingPayload = try schedulingPayload(kind: .released, event: next)
            }
            let term = try current.planningState()?.term ?? current.termIdentity()
            next.planningPayload = try planningPayload(term: term, current: current, changedMovie: false)
            next.updatedAt = requestedAt
            return next
        }
        var next = current
        next.note = note.applying(to: current.note)
        next.suggestedMovie = suggestedMovie.applying(to: current.suggestedMovie)
        if let status { next.status = status }
        let currentStart = try MovieNightTermIdentity.milliseconds(current.proposedStart)
        let targetStart = try proposedStart.map { try MovieNightTermIdentity.milliseconds($0) }
        let moved = targetStart.map { $0 != currentStart } ?? false
        if moved, let proposedStart {
            let term = try MovieNightTermIdentity(groupID: current.groupId, eventID: current.id,
                revisionID: operationID, start: proposedStart)
            next.proposedStart = term.date
            next.status = next.status == .cancelled ? .cancelled : .open
            next.planningPayload = try planningPayload(term: term, current: current, changedMovie: next.suggestedMovie != current.suggestedMovie)
        }
        guard next.note != current.note || next.suggestedMovie != current.suggestedMovie
                || next.status != current.status || moved else { return current }
        // Information-only edits retain the complete existing term (or legacy
        // nil). Legacy answers must remain valid until a real move occurs.
        if !moved {
            let term = try current.planningState()?.term ?? current.termIdentity()
            next.planningPayload = try planningPayload(term: term, current: current, changedMovie: next.suggestedMovie != current.suggestedMovie)
        }
        // Keep release evidence. An omitted optional field alone cannot prove
        // that a remote producer intentionally removed an explicit fact.
        if current.schedulingPayload != nil,
           moved || current.status == .cancelled || next.status == .cancelled {
            next.schedulingPayload = try schedulingPayload(kind: .released, event: next)
        }
        next.updatedAt = requestedAt
        return next
    }

    private func schedulingPayload(kind: MovieNightSchedulingState.Kind,
                                   event: MovieNightEvent) throws -> MovieNightPlanningPayload {
        try MovieNightPlanningPayload(MovieNightSchedulingState(kind: kind,
            term: event.termIdentity(), operationID: operationID,
            memberID: event.proposerUserId, memberName: event.proposerName,
            changedAt: requestedAt))
    }

    private func planningPayload(term: MovieNightTermIdentity, current: MovieNightEvent,
                                 changedMovie: Bool) throws -> MovieNightPlanningPayload {
        let prior = try current.planningState()
        let revision = changedMovie ? operationID : prior?.effectiveMovieRevisionID
        return try MovieNightPlanningPayload(MovieNightPlanningState(term: term, operationID: operationID,
            movieRevisionID: revision, filmSelectionOperations: prior?.filmSelectionOperations ?? []))
    }

    /// Date codecs can round Unix/reference epoch conversion by a fraction of a
    /// microsecond. Millisecond instants and semantic fields form the baseline.
    static func matches(_ a: MovieNightEvent, _ b: MovieNightEvent) throws -> Bool {
        let sameStart = try MovieNightTermIdentity.milliseconds(a.proposedStart) == MovieNightTermIdentity.milliseconds(b.proposedStart)
        let sameCreation = try MovieNightTermIdentity.milliseconds(a.createdAt) == MovieNightTermIdentity.milliseconds(b.createdAt)
        return a.id == b.id && a.groupId == b.groupId && sameStart
            && a.proposerUserId == b.proposerUserId && a.proposerName == b.proposerName
            && a.suggestedMovie == b.suggestedMovie && a.note == b.note && a.status == b.status
            && a.planningPayload == b.planningPayload && a.completionPayload == b.completionPayload
            && a.schedulingPayload == b.schedulingPayload
            && sameCreation
    }
}
