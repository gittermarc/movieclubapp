import CloudKit
import Foundation

@MainActor
enum MovieNightCompletionLiveAccess {
    /// Same authoritative discovery / legacy routing rule as the central refresh.
    /// A cached group name or a successful upload is not an admission ticket.
    static func ticket(context: MovieRatingWriteContext, groups: CloudKitGroupStore) -> GroupDiscoveryTicket? {
        let result = groups.discovery
        guard let group = context.groupId, result.isCurrent, groups.isCurrent(result.ticket),
              result.account == .available else { return nil }
        if let entry = result.entry(for: group), groups.canUseCloudActions(for: entry.context) {
            return result.ticket
        }
        if !group.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           UUID(uuidString: group) == nil, result.problem(for: group) == nil,
           result.phase == .loaded, result.owned.isComplete, result.shared.isComplete {
            return result.ticket
        }
        return nil
    }

    /// Read-only admission for this action, never a schema change or a write probe.
    /// Shared groups additionally require the current participant's readWrite
    /// permission. A denied/unknown share cannot move a film locally.
    static func verify(context: MovieRatingWriteContext, groups: CloudKitGroupStore) async throws {
        guard DataSafetyRuntime.allowsLiveServices else { throw DataSafetyIsolationError.liveServiceDisabled }
        guard let group = context.groupId, let ticket = ticket(context: context, groups: groups) else {
            throw MovieNightCompletionWorkflowError.unavailable
        }
        if let entry = groups.discovery.entry(for: group) {
            let admission = try await groups.verifyAccessibleGroupForAction(entry.context)
            try groups.requireCurrentGroupAccess(ticket)
            guard admission.ticket == ticket else { throw MovieNightCompletionWorkflowError.unavailable }
            if admission.context.scope == .shared {
                let zone = CKRecordZone.ID(zoneName: admission.context.zoneName, ownerName: admission.context.ownerName)
                let rootID = CKRecord.ID(recordName: group, zoneID: zone)
                let root = try await groups.withCurrentGroupAccess(ticket: ticket) {
                    try await groups.sharedDB.record(for: rootID)
                }
                guard root.recordType == CloudKitGroupStore.groupRecordType,
                      let reference = root.share else { throw MovieNightCompletionWorkflowError.unavailable }
                let record = try await groups.withCurrentGroupAccess(ticket: ticket) {
                    try await groups.sharedDB.record(for: reference.recordID)
                }
                guard let share = record as? CKShare, let participant = share.currentUserParticipant,
                      participant.acceptanceStatus == .accepted, participant.permission == .readWrite else {
                    throw GroupDiscoveryFailure(kind: .permissionDenied,
                        message: "Für diese geteilte Gruppe besteht keine bestätigte Schreibberechtigung.")
                }
            }
        } else {
            // The existing public legacy schema has no per-share permission.
            // Require the available current account; transport errors still use
            // its existing durable queue rather than a destructive probe write.
            let account = try await groups.discoveryReader.accountStatus()
            try groups.requireCurrentGroupAccess(ticket)
            try groups.requireAvailableGroupAccount(account)
        }
        try groups.requireCurrentGroupAccess(ticket)
    }
}
