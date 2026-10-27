import Foundation

/// Facts emitted at the existing stores' actual read/mutation boundaries.
/// A cache publication, profile switch or failed read is never a deletion proof.
@MainActor
enum MovieNightReminderDomainEvidence {
    case nightChanged
    case nightGroupsChanged(groupIDs: Set<String>)
    case localEventChanged(groupID: String, eventID: UUID)
    case membersChanged(groupID: String)
    case eventRemoved(groupID: String, eventID: UUID)
    case membersRemoved(groupID: String, memberIDs: Set<UUID>)
    case nightRead(groupID: String, context: MovieRatingWriteContext?, activationID: UUID,
                   sessionID: UUID, events: [MovieNightEvent], responses: [MovieNightResponse],
                   confirmedEventIDs: Set<UUID>?)
    case memberRead(groupID: String, context: MovieRatingWriteContext?, activationID: UUID,
                    sessionID: UUID, memberIDs: Set<UUID>, memberNames: [UUID: String])
    case nightReadFailed(groupID: String)
    case memberReadFailed(groupID: String)
    case nightSourceInvalidated
    case memberSourceInvalidated
}
