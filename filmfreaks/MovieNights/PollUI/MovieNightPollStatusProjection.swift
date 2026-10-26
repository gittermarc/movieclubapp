import Foundation

nonisolated struct MovieNightPollStatusNotice: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let detail: String
}

/// Combines repeated reports of one cloud problem without hiding independent
/// unreadable local data. Raw server diagnostics never become view content.
nonisolated enum MovieNightPollStatusProjection {
    static func project(issue: String?, read: DomainRefreshResult?, syncError: String?,
                        useCloud: Bool, hasUnreadableData: Bool) -> [MovieNightPollStatusNotice] {
        let readMessage: String?
        if let read, case .failed(let message, _) = read { readMessage = message }
        else { readMessage = nil }
        let cloudMessages = [readMessage, syncError].compactMap { $0 }
        let issueIsCloud = issue.map { value in
            cloudMessages.contains(value) || MovieNightPollCloudIssue.schemaIsMissing(in: value)
        } ?? false
        var notices: [MovieNightPollStatusNotice] = []
        if hasUnreadableData || (issue != nil && !issueIsCloud) {
            notices.append(.init(id: "data", title: "Abstimmungsdaten prüfen",
                detail: "Einige gespeicherte Abstimmungsdaten konnten nicht vollständig geprüft werden. Lesbare Abstimmungen und Antworten bleiben erhalten."))
        }
        var details: [String] = []
        for message in cloudMessages {
            let detail = MovieNightPollCloudIssue.displayMessage(for: message)
            if !details.contains(detail) { details.append(detail) }
        }
        if let issue, MovieNightPollCloudIssue.schemaIsMissing(in: issue),
           !details.contains(MovieNightPollCloudIssue.schemaMessage) {
            details.append(MovieNightPollCloudIssue.schemaMessage)
        }
        if !details.isEmpty {
            let title: String
            if details == [MovieNightPollCloudIssue.schemaMessage] {
                title = "Abstimmungen in iCloud noch nicht verfügbar"
            } else {
                title = details.count > 1 || (readMessage != nil && syncError != nil) ? "iCloud-Aktualisierung fehlgeschlagen"
                : (readMessage != nil ? "Cloudabruf fehlgeschlagen" : "Synchronisierung fehlgeschlagen")
            }
            notices.append(.init(id: "cloud", title: title,
                detail: details.joined(separator: "\n\n")))
        } else if useCloud && read != .succeeded {
            notices.append(.init(id: "cloud", title: "Cloudstand noch nicht bestätigt",
                detail: "Die sichtbaren Daten sind der gespeicherte Stand. Ein ungeprüfter Abruf bestätigt keine leere Liste."))
        }
        return notices
    }
}
