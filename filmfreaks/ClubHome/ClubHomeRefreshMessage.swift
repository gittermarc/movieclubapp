import Foundation

/// Explains a failed poll read without treating a successful unrelated write as recovery.
nonisolated enum ClubHomeRefreshMessage {
    static func project(movieIssue: String?, memberIssue: String?, movieNightIssue: String?,
                        pollRead: DomainRefreshResult?) -> String? {
        let pollIssue: String?
        if let pollRead, case .failed(let message, _) = pollRead {
            pollIssue = message
        } else {
            pollIssue = nil
        }
        let nightIssues = [movieNightIssue, pollIssue].compactMap { $0 }
        let hasSchemaIssue = nightIssues.contains { MovieNightPollCloudIssue.schemaIsMissing(in: $0) }
        let hasOtherNightIssue = nightIssues.contains { !MovieNightPollCloudIssue.schemaIsMissing(in: $0) }
        let hasOtherIssue = movieIssue != nil || memberIssue != nil || hasOtherNightIssue
        if hasSchemaIssue {
            let otherMessage = hasOtherIssue
                ? " Weitere Inhalte konnten ebenfalls noch nicht vollständig aktualisiert werden."
                : ""
            return MovieNightPollCloudIssue.schemaMessage + otherMessage
        }
        if hasOtherIssue {
            return "Die Aktualisierung ist noch nicht vollständig. Du siehst den zuletzt verfügbaren Stand. Zum Wiederholen nach unten ziehen."
        }
        return nil
    }
}
