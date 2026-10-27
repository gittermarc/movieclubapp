import Foundation

nonisolated enum MovieNightCalendarError: Error, LocalizedError, Equatable, Sendable {
    case invalidContext, missingEvent, notFuture, completed, unreadablePlanning, unreadableScheduling, notScheduled

    var errorDescription: String? {
        switch self {
        case .invalidContext: return "Gruppe oder ausgewähltes Mitglied haben sich geändert. Öffne den Filmabend erneut."
        case .missingEvent: return "Der ursprüngliche Filmabend ist nicht mehr eindeutig vorhanden."
        case .notFuture: return "Nur ein zukünftiger Filmabend kann übernommen werden."
        case .completed: return "Dieser Filmabend wurde bereits abgeschlossen oder sein Abschluss ist nicht lesbar."
        case .unreadablePlanning: return "Die Terminplanung ist nicht lesbar."
        case .unreadableScheduling: return "Die Festlegung ist nicht lesbar."
        case .notScheduled: return "Der Filmabend muss geplant oder ausdrücklich festgelegt sein."
        }
    }
}

/// A personal read projection. It grants no group mutation or CloudKit rights.
nonisolated enum MovieNightCalendarEligibility {
    static func validate(eventID: UUID, groupID: String, events: [MovieNightEvent],
                         responses: [MovieNightResponse], memberIDs: Set<UUID>?, now: Date) throws -> MovieNightEvent {
        guard !groupID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw MovieNightCalendarError.invalidContext
        }
        let matches = events.filter { $0.id == eventID }
        guard matches.count == 1, let event = matches.first, event.groupId == groupID else {
            throw MovieNightCalendarError.missingEvent
        }
        guard event.proposedStart > now else { throw MovieNightCalendarError.notFuture }
        guard event.completionPayload == nil else { throw MovieNightCalendarError.completed }
        guard event.planningIssue == nil else { throw MovieNightCalendarError.unreadablePlanning }
        guard event.schedulingIssue == nil else { throw MovieNightCalendarError.unreadableScheduling }
        // No inferred unanimity when the caller cannot identify the member basis.
        guard event.hasExplicitScheduling || memberIDs != nil else { throw MovieNightCalendarError.notScheduled }
        guard MovieNightEffectiveResponses.status(event: event, responses: responses,
            members: memberIDs ?? []) == .scheduled else { throw MovieNightCalendarError.notScheduled }
        return event
    }
}
