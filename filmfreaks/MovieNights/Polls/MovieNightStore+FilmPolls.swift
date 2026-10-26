import Foundation

extension MovieNightStore {
    /// Multiple open polls are returned explicitly. This local projection is
    /// not a promise of globally unique creation across concurrent devices.
    func openFilmPolls(groupID: String, eventID: UUID) -> [MovieNightPoll] {
        (pollsByGroup[groupID] ?? []).filter {
            (try? $0.filmContent().eventID) == eventID && (try? $0.status()) == .open
        }.sorted {
            if $0.createdAt != $1.createdAt { return $0.createdAt < $1.createdAt }
            return $0.id.uuidString < $1.id.uuidString
        }
    }

    func validateFilmPollDelivery(_ records: [MovieNightPollRecord]) throws {
        for record in records {
            guard let eventID = record.command.filmEventID else { continue }
            guard completionPermits.isEmpty,
                  try planningIsBlocked?(record.groupID, eventID) != true else {
                throw MovieNightPollError.conflict
            }
            let matches = (eventsByGroup[record.groupID] ?? []).filter { $0.id == eventID }
            guard matches.count == 1 else { throw MovieNightPollError.conflict }
            try MovieNightFilmPollEventEligibility.validate(record.command.targetPoll, event: matches.first,
                actorID: record.actorID, creating: false)
        }
    }
}
