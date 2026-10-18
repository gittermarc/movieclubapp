import Foundation
@testable import filmfreaks

/// The production store executes its complete discovery path against this reader.
/// No CloudKit container, subscriptions, or network monitor is created by the fixture.
@MainActor
final class GroupDiscoveryTestReader: GroupDiscoveryReading {
    var account: GroupDiscoveryAccount = .available
    var accountFailure: GroupDiscoveryFailure?
    var ownedZones: [GroupDiscoveryZone] = []
    var sharedZones: [GroupDiscoveryZone] = []
    var ownedFailure: GroupDiscoveryFailure?
    var sharedFailure: GroupDiscoveryFailure?
    var roots: [String: GroupContext] = [:]
    var rootFailures: [String: any Error] = [:]
    var beforeAccount: (@MainActor () async -> Void)?
    var beforeRoot: (@MainActor (GroupDiscoveryZone, GroupScope) async -> Void)?
    let accountsEntered = TestEventCounter()
    let rootsEntered = TestEventCounter()
    private(set) var requestedScopes: [GroupScope] = []
    private(set) var requestedRoots: [GroupDiscoveryZone] = []

    func accountStatus() async throws -> GroupDiscoveryAccount {
        let answer = account
        let failure = accountFailure
        accountsEntered.increment()
        await beforeAccount?()
        if let failure { throw failure }
        return answer
    }

    func zones(in scope: GroupScope) async throws -> [GroupDiscoveryZone] {
        requestedScopes.append(scope)
        if let failure = scope == .private ? ownedFailure : sharedFailure { throw failure }
        return scope == .private ? ownedZones : sharedZones
    }

    func root(in zone: GroupDiscoveryZone, scope: GroupScope) async throws -> GroupContext {
        // Capture before suspension so a later response can deliberately be stale.
        let answer = roots[zone.zoneName]
        let failure = rootFailures[zone.zoneName]
        requestedRoots.append(zone)
        rootsEntered.increment()
        await beforeRoot?(zone, scope)
        if let failure { throw failure }
        guard let answer else {
            throw GroupDiscoveryFailure(kind: .missing, message: "Gruppen-Root fehlt.")
        }
        return answer
    }

    func add(_ context: GroupContext) {
        let zone = GroupDiscoveryZone(zoneName: context.zoneName, ownerName: context.ownerName)
        if context.scope == .private { ownedZones.append(zone) }
        else { sharedZones.append(zone) }
        roots[context.zoneName] = context
    }
}

@MainActor
enum GroupDiscoveryTestFixtures {
    static let temporary = GroupDiscoveryFailure(
        kind: .temporary, message: "Netzwerk gerade nicht erreichbar.", retryAfter: 2
    )
    static let denied = GroupDiscoveryFailure(kind: .permissionDenied, message: "Zugriff verweigert.")
    static let missing = GroupDiscoveryFailure(kind: .missing, message: "Gruppe wurde entfernt.")

    static func context(
        id: String = "11111111-1111-4111-8111-111111111111",
        name: String = "Filmclub", scope: GroupScope = .private
    ) -> GroupContext {
        GroupContext(id: id, name: name, scope: scope, zoneName: "group.\(id)", ownerName: "owner")
    }

    static func cache(_ context: GroupContext, in defaults: UserDefaults, center: NotificationCenter) {
        GroupContextStore.upsert(context, defaults: defaults, notificationCenter: center)
    }
}
