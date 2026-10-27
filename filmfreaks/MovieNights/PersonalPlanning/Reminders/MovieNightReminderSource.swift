import Foundation

nonisolated enum MovieNightReminderSourceRead: Sendable {
    case complete, notLoaded, partial, temporary
}

/// All three domains must be authoritatively known for this source. A cached
/// store, partial read or ordinary profile switch cannot construct a loss fact.
nonisolated struct MovieNightReminderSourceFacts: Equatable, Sendable {
    let event: MovieNightEvent
    let responses: [MovieNightResponse]
    let memberIDs: Set<UUID>
    let groupName: String
    let memberName: String
}

nonisolated enum MovieNightReminderSource: Equatable, Sendable {
    case available(MovieNightReminderSourceFacts)
    /// Only the process owner may reuse a previously confirmed personal
    /// checkpoint after checking current access and account suspension.
    case confirmedCheckpoint(MovieNightReminderEvidence)
    case unresolved(MovieNightReminderState)
    case removed, membershipLost, groupAccessLost

    /// Omission is unknown unless the caller has an explicit removal proof.
    /// Completeness belongs to the read that produced these values, not array size.
    static func project(key: MovieNightReminderKey, events: [MovieNightEvent],
                        responses: [MovieNightResponse], memberIDs: Set<UUID>?,
                        groupName: String, memberName: String, read: MovieNightReminderSourceRead,
                        confirmedRemoval: Bool = false,
                        confirmedAccessLoss: Bool = false) -> Self {
        if confirmedAccessLoss { return .groupAccessLost }
        if confirmedRemoval { return .removed }
        switch read {
        case .notLoaded: return .unresolved(.notLoaded)
        case .partial: return .unresolved(.partial)
        case .temporary: return .unresolved(.temporary)
        case .complete: break
        }
        guard let memberIDs else { return .unresolved(.missingFacts) }
        guard memberIDs.contains(key.memberID) else { return .membershipLost }
        let matches = events.filter { $0.id == key.eventID }
        guard matches.count <= 1 else { return .unresolved(.ambiguousSource) }
        guard let event = matches.first, event.groupId == key.groupID else {
            return .unresolved(.missingFacts)
        }
        return .available(MovieNightReminderSourceFacts(event: event, responses: responses,
            memberIDs: memberIDs, groupName: groupName, memberName: memberName))
    }
}

/// Only the scheduling signature is persisted. Names are display metadata;
/// recipient identity always remains the selected UUID in the personal key.
nonisolated struct MovieNightReminderMessage: Codable, Hashable, Sendable {
    let groupName: String
    let memberName: String
    let movieTitle: String?
    let note: String?

    var title: String { movieTitle.map { "Filmabend: \($0)" } ?? "Filmabend" }
    var body: String {
        var lines = ["\(groupName) · Für \(memberName)"]
        if let note { lines.append(note) }
        return lines.joined(separator: "\n")
    }
}

nonisolated struct MovieNightReminderEvidence: Codable, Equatable, Sendable {
    var schemaVersion: Int = 1
    let state: MovieNightReminderState
    let term: MovieNightTermIdentity?
    let message: MovieNightReminderMessage?

    func validate(key: MovieNightReminderKey) throws {
        guard schemaVersion == 1 else { throw MovieNightReminderValueError.invalid }
        if let term { try term.validate(groupID: key.groupID, eventID: key.eventID) }
        if state == .ready || state == .leadElapsed || state == .startPassed || state == .proposal || state == .declined {
            guard term != nil, message != nil else { throw MovieNightReminderValueError.invalid }
        }
    }
}
