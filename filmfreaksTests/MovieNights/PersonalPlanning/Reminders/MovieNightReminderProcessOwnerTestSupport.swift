import Foundation
@testable import filmfreaks

/// Real isolated stores, local discovery and a completely controlled OS client.
/// Construction accepts the wish, but supplies no authoritative source proof.
@MainActor
final class ReminderOwnerFixture {
    let f: CompletionWorkflowFixture
    let event: MovieNightEvent
    let key: MovieNightReminderKey
    let now: Date
    let preferences: MovieNightReminderPreferenceStore
    let preferencePersistence: ReminderStoragePersistence
    let ledger: MovieNightReminderSourceLedger
    let ledgerPersistence: ReminderStoragePersistence
    let client: MovieNightReminderSystemFake
    let groups: CloudKitGroupStore
    let groupReader: GroupDiscoveryTestReader
    let owner: MovieNightReminderProcessOwner

    init(_ f: CompletionWorkflowFixture) async throws {
        var event = f.event
        event.schedulingPayload = try MovieNightPlanningPayload(MovieNightSchedulingState(
            kind: .established, term: event.termIdentity(), operationID: UUID(),
            memberID: f.member.id, memberName: f.member.name, changedAt: event.createdAt))
        f.nights.eventsByGroup[f.group] = [event]
        f.nights.responsesByGroup[f.group] = []
        let instant = event.proposedStart.addingTimeInterval(-90_000)
        let key = MovieNightReminderKey(groupID: f.group, memberID: f.member.id, eventID: event.id)
        let preferencePersistence = ReminderStoragePersistence()
        let preferences = MovieNightReminderPreferenceStore(persistence: preferencePersistence)
        let ledgerPersistence = ReminderStoragePersistence()
        let ledger = MovieNightReminderSourceLedger(persistence: ledgerPersistence)
        let client = MovieNightReminderSystemFake()
        let groupReader = GroupDiscoveryTestReader()
        let groups = CloudKitGroupStore(reader: groupReader, defaults: f.resources.defaults,
            notificationCenter: NotificationCenter())
        _ = await groups.refresh()
        let admission = try ReminderStorageAdmission(key: key, event: event)
        let source = MovieNightReminderSource.available(MovieNightReminderSourceFacts(
            event: event, responses: [], memberIDs: Set(f.users.users.map(\.id)),
            groupName: "Unser Club", memberName: f.member.name))
        _ = try await preferences.set(MovieNightReminderCommand(operationID: UUID(), key: key,
            leadTime: .twoHours), admission: admission, source: source, now: instant)
        let permissions = NotificationsPermissionManager(settings: { .authorized },
            requestAuthorization: { true })
        let owner = MovieNightReminderProcessOwner(movies: f.movies, users: f.users,
            nights: f.nights, groups: groups, preferences: preferences, ledger: ledger,
            client: client, permissions: permissions, now: { instant },
            allowsRuntime: { true }, observesSystem: false)
        self.f = f
        self.event = event
        self.key = key
        self.now = instant
        self.preferences = preferences
        self.preferencePersistence = preferencePersistence
        self.ledger = ledger
        self.ledgerPersistence = ledgerPersistence
        self.client = client
        self.groups = groups
        self.groupReader = groupReader
        self.owner = owner
    }

    func confirmNight(confirmedEventIDs: Set<UUID>? = nil) {
        owner.receive(.nightRead(groupID: f.group, context: f.movies.ratingWriteContext,
            activationID: f.nights.activationRevision, sessionID: f.nights.refreshSessionID,
            events: f.nights.eventsByGroup[f.group] ?? [],
            responses: f.nights.responsesByGroup[f.group] ?? [], confirmedEventIDs: confirmedEventIDs))
    }

    func confirmMembers(ids: Set<UUID>? = nil) {
        let ids = ids ?? Set(f.users.users.map(\.id))
        owner.receive(.memberRead(groupID: f.group, context: f.movies.ratingWriteContext,
            activationID: f.users.groupActivationID, sessionID: f.users.refreshSessionID,
            memberIDs: ids, memberNames: Dictionary(f.users.users.map { ($0.id, $0.name) },
                uniquingKeysWith: { _, latest in latest })))
    }

    func confirmSources() {
        confirmNight()
        confirmMembers()
    }

    func waitUntilIdle() async {
        await owner.reconciler.waitUntilIdle()
    }
}
