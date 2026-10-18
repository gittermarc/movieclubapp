import Foundation

extension MovieRatingFlowSession {
    /// A global route may leave only after the latest visible draft revision is
    /// durable. A final queued binding update can arrive during the first write.
    /// This never submits a rating and leaves this session usable after failure.
    func checkpointForNavigation() async -> Bool {
        guard !isSelectingMember else { return false }
        while true {
            let revision = editor.draftRevision
            guard await close(), !isSelectingMember else { return false }
            if editor.draftRevision == revision { return true }
        }
    }
}
