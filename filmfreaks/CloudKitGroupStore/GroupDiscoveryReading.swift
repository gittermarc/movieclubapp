import Foundation

nonisolated struct GroupDiscoveryZone: Equatable, Sendable {
    let zoneName: String
    let ownerName: String
}

/// Values only: isolated tests never need to construct a CloudKit container.
@MainActor
protocol GroupDiscoveryReading {
    func accountStatus() async throws -> GroupDiscoveryAccount
    func zones(in scope: GroupScope) async throws -> [GroupDiscoveryZone]
    func root(in zone: GroupDiscoveryZone, scope: GroupScope) async throws -> GroupContext
}

enum GroupDiscoveryValidation {
    static func isValid(_ context: GroupContext) -> Bool {
        !context.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        context.id == context.id.trimmingCharacters(in: .whitespacesAndNewlines) &&
        context.zoneName == "group.\(context.id)" &&
        !context.ownerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static func groupID(in zone: GroupDiscoveryZone) -> String? {
        let prefix = "group."
        guard zone.zoneName.hasPrefix(prefix) else { return nil }
        let identifier = String(zone.zoneName.dropFirst(prefix.count))
        guard !identifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              identifier == identifier.trimmingCharacters(in: .whitespacesAndNewlines),
              !zone.ownerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return identifier
    }
}
