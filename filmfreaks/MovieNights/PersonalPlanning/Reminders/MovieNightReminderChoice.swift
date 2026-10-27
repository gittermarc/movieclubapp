import Foundation

nonisolated struct MovieNightReminderKey: Codable, Hashable, Sendable {
    let groupID: String
    let memberID: UUID
    let eventID: UUID

    var isValid: Bool {
        !groupID.isEmpty && groupID == groupID.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var sortKey: String { "\(groupID)|\(memberID.uuidString)|\(eventID.uuidString)" }
}

nonisolated enum MovieNightReminderLeadTime: String, Codable, CaseIterable, Sendable {
    case off, thirtyMinutes, twoHours, twentyFourHours

    var duration: TimeInterval? {
        switch self {
        case .off: return nil
        case .thirtyMinutes: return 1_800
        case .twoHours: return 7_200
        case .twentyFourHours: return 86_400
        }
    }

    var title: String {
        switch self {
        case .off: return "Aus"
        case .thirtyMinutes: return "30 Minuten vorher"
        case .twoHours: return "2 Stunden vorher"
        case .twentyFourHours: return "24 Stunden vorher"
        }
    }
}

/// These states describe the desired plan, never an OS scheduling result.
nonisolated enum MovieNightReminderState: String, Codable, Sendable {
    case ready, notLoaded, partial, temporary, missingFacts, ambiguousSource
    case unreadablePlanning, unreadableScheduling, unreadableCompletion
    case proposal, declined, leadElapsed, startPassed
    case disabled, cancelled, completed, removed, membershipLost, groupAccessLost

    var isTerminal: Bool {
        switch self {
        case .disabled, .cancelled, .completed, .removed, .membershipLost, .groupAccessLost: return true
        default: return false
        }
    }

    var isUnresolved: Bool {
        switch self {
        case .notLoaded, .partial, .temporary, .missingFacts, .ambiguousSource,
             .unreadablePlanning, .unreadableScheduling, .unreadableCompletion: return true
        default: return false
        }
    }
}

nonisolated struct MovieNightReminderCommand: Codable, Equatable, Sendable {
    let operationID: UUID
    let key: MovieNightReminderKey
    let leadTime: MovieNightReminderLeadTime
}

/// One current choice and its small scheduling checkpoint per personal key.
/// It contains no second collection of MovieNightEvent values.
nonisolated struct MovieNightReminderChoice: Codable, Equatable, Sendable {
    var schemaVersion: Int = 1
    var key: MovieNightReminderKey
    var choiceID: UUID
    var leadTime: MovieNightReminderLeadTime
    var generation: UInt64
    var memberName: String
    var changedAt: Date
    var endReason: MovieNightReminderState?
    var evidence: MovieNightReminderEvidence?

    var recipientLabel: String { "\(memberName) · Profil \(key.memberID.uuidString)" }

    func validate() throws {
        guard schemaVersion == 1, key.isValid, generation > 0,
              changedAt.timeIntervalSinceReferenceDate.isFinite,
              endReason == nil || endReason?.isTerminal == true,
              (leadTime == .off) == (endReason == .disabled) else {
            throw MovieNightReminderValueError.invalid
        }
        if let evidence {
            try evidence.validate(key: key)
            guard endReason == nil || evidence.state == endReason else {
                throw MovieNightReminderValueError.invalid
            }
            guard !evidence.state.isTerminal || endReason == evidence.state else {
                throw MovieNightReminderValueError.invalid
            }
        } else if let endReason, endReason != .disabled {
            throw MovieNightReminderValueError.invalid
        }
    }
}

nonisolated enum MovieNightReminderValueError: Error, Equatable, Sendable {
    case invalid, generationExhausted
}
