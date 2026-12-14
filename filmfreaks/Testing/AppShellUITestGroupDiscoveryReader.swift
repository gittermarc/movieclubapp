#if DEBUG
import Foundation

/// Opt-in value reader used by the real group's refresh path, never a CloudKit container.
@MainActor
final class AppShellUITestGroupDiscoveryReader: GroupDiscoveryReading {
    let scenario: String
    private var attempt = 0
    private var hasRecovered = false
    private let heldAccount = AsyncStream<Void>.makeStream()

    init(scenario: String) { self.scenario = scenario }

    static func makeIfRequested() -> AppShellUITestGroupDiscoveryReader? {
        if let scenario = AppShellUITestConfiguration.groupDiscoveryScenario {
            return Self(scenario: scenario)
        }
        return AppShellUITestConfiguration.appRefreshScenario.map { Self(scenario: "app-refresh-\($0)") }
    }

    func recover() { hasRecovered = true }

    var cachedContexts: [GroupContext] {
        if scenario == "measurement" { return [Self.measurementGroup] }
        return scenario == "empty" ? [] : [fixtureGroup(.private), fixtureGroup(.shared)]
    }

    static var measurementGroup: GroupContext {
        let id = AppShellUITestFixture.groupA
        return GroupContext(id: id, name: "Messclub", scope: .private,
                            zoneName: "group.\(id)", ownerName: "shell-fixture-owner")
    }

    /// Cache and verified reader agree on the same IDs and display names.
    private func fixtureGroup(_ scope: GroupScope) -> GroupContext {
        var group = scope == .private ? Self.ownedContext : Self.sharedContext
        if scenario == "accessible-groups" {
            group.name = group.isShared
                ? "Gemeinsame Filmrunde am Mittwoch für unsere Nachbarn und ihre Freunde im Westen"
                : "Filmkreis am alten Kino für alle Freunde der langen Samstagabende im Herbst"
        }
        return group
    }

    var initialGroupID: String? { cachedContexts.first?.id }

    func accountStatus() async throws -> GroupDiscoveryAccount {
        attempt += 1
        if scenario == "app-refresh-account-unresolved", !hasRecovered { return .couldNotDetermine }
        if scenario == "loading" {
            // The UI observes the genuine in-flight state without timing-based sleeps.
            for await _ in heldAccount.stream { }
            try Task.checkCancellation()
        }
        return .available
    }

    func zones(in scope: GroupScope) async throws -> [GroupDiscoveryZone] {
        if scenario == "measurement" {
            let group = Self.measurementGroup
            return scope == .private ? [GroupDiscoveryZone(zoneName: group.zoneName, ownerName: group.ownerName)] : []
        }
        if scenario == "shell-default" {
            return scope == .private ? [AppShellUITestFixture.groupA, AppShellUITestFixture.groupB].map {
                GroupDiscoveryZone(zoneName: "group.\($0)", ownerName: "shell-fixture-owner")
            } : []
        }
        if scenario == "app-refresh-offline", !hasRecovered { throw Self.offlineFailure }
        if scenario == "empty" { return [] }
        if scenario == "offline" || (scenario == "retry" && attempt == 1) {
            throw Self.offlineFailure
        }
        if (scenario == "partial-private" && scope == .shared) ||
            (scenario == "partial-shared" && scope == .private) {
            throw Self.offlineFailure
        }
        let context = fixtureGroup(scope)
        return [GroupDiscoveryZone(zoneName: context.zoneName, ownerName: context.ownerName)]
    }

    func root(in zone: GroupDiscoveryZone, scope: GroupScope) async throws -> GroupContext {
        if scenario == "measurement" { return Self.measurementGroup }
        if scenario == "shell-default", let groupID = GroupDiscoveryValidation.groupID(in: zone) {
            return GroupContext(id: groupID, name: groupID == AppShellUITestFixture.groupA ? "Shell-Gruppe A" : "Shell-Gruppe B",
                scope: scope, zoneName: zone.zoneName, ownerName: zone.ownerName)
        }
        if scenario == "unavailable" {
            throw GroupDiscoveryFailure(kind: .permissionDenied,
                message: "Isolierter Gruppentest: Zugriff auf diese Gruppe wurde entzogen.")
        }
        return fixtureGroup(scope)
    }

    static let ownedID = "87F741F2-01DA-4652-86D9-77B887144511"
    static let sharedID = "F8CE2D18-0688-442A-8AB6-23FDD71D5912"
    static let offlineMessage = [
        "Isolierter Gruppentest: Verbindung zu iCloud unterbrochen.",
        "Die vorhandene Gruppenauswahl bleibt gespeichert.",
        "Dieser vollständige Gruppenfehler gehört nicht zum Film- oder Mitgliederstatus."
    ].joined(separator: "\n")
    static var offlineFailure: GroupDiscoveryFailure {
        GroupDiscoveryFailure(kind: .temporary, message: offlineMessage)
    }
    static var ownedContext: GroupContext {
        context(id: ownedID, name: "Prüfgruppe Eigene", scope: .private)
    }
    static var sharedContext: GroupContext {
        context(id: sharedID, name: "Prüfgruppe Geteilte", scope: .shared)
    }
    private static func context(id: String, name: String, scope: GroupScope) -> GroupContext {
        GroupContext(id: id, name: name, scope: scope,
            zoneName: "group.\(id)", ownerName: "isolated-group-discovery-owner")
    }
}
#endif
