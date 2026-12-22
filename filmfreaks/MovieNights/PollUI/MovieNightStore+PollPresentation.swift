import Foundation

extension MovieNightStore {
    /// Keep publication distinct from the creator's (initially absent) ballot.
    func pollPublicationSyncMessage(groupID: String, pollID: UUID) -> String? {
        guard let receipt = pollRecords.first(where: {
            $0.groupID == groupID && $0.pollID == pollID && $0.command.createsPoll
        }) else { return nil }
        if receipt.sourceRemoved == true { return "Die ursprüngliche Abstimmung wurde entfernt." }
        if receipt.cloudPending {
            if let error = lastCloudSyncErrorByGroup[groupID] {
                return "Lokal gespeichert. Synchronisierung fehlgeschlagen. \(MovieNightPollCloudIssue.displayMessage(for: error))"
            }
            return MovieNightPollOutcome.acceptedPendingSync(receipt.id).message
        }
        return cloudSyncCoordinator == nil ? "Abstimmung gespeichert." : "Abstimmung gespeichert · Synchronisierung bestätigt."
    }

    /// Receipt metadata only: rendering does not touch a repository or journal.
    func pollSyncMessage(groupID: String, pollID: UUID, memberID: UUID? = nil) -> String? {
        let records = pollRecords.filter { record in
            record.groupID == groupID && record.pollID == pollID &&
                (memberID == nil || record.ballot?.memberID == memberID)
        }
        if records.contains(where: { $0.sourceRemoved == true }) {
            return "Die Quelle wurde entfernt. Bereits gespeicherte Antworten bleiben im lokalen Nachweis erhalten."
        }
        if records.contains(where: { $0.cloudPending }) {
            let subject = memberID == nil ? "Änderungen" : "Deine Antwort"
            if let error = lastCloudSyncErrorByGroup[groupID] {
                return "\(subject) lokal dauerhaft gespeichert. Synchronisierung fehlgeschlagen. \(MovieNightPollCloudIssue.displayMessage(for: error))"
            }
            return "\(subject) lokal dauerhaft gespeichert · Synchronisierung ausstehend."
        }
        if !records.isEmpty {
            return cloudSyncCoordinator == nil ? "Gespeichert." : "Gespeichert · Synchronisierung bestätigt."
        }
        return nil
    }
}
