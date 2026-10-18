import Foundation

extension ClubHomeContext {
    /// Presentation consumers retain the complete activation, including a
    /// personal A -> B -> A roundtrip. Public bitmaps may still share a cache.
    var clubImageIdentity: String {
        [writeContext.groupId ?? "local", writeContext.activationID.uuidString,
         personalActivationID?.uuidString ?? "none", selectedUserID?.uuidString ?? "none"]
            .joined(separator: "|")
    }
}
