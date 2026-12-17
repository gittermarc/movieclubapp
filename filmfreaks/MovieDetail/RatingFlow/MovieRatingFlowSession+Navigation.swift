import Foundation

extension MovieRatingFlowSession {
    /// A global route may leave only after the latest visible draft revision is
    /// durable. A final queued binding update can arrive during the first write.
    /// This never submits a rating and leaves this session usable after failure.
    func checkpointForNavigation() async -> Bool {
        while true {
            guard !isSelectingMember, await editor.waitForSubmissionBeforeNavigation(),
                  !isSelectingMember else { return false }
            let operation = saveOperationID
            let revision = editor.draftRevision
            guard await close(), !isSelectingMember, !Task.isCancelled else { return false }
            if !editor.isSaving, saveOperationID == operation, editor.draftRevision == revision { return true }
        }
    }
}
