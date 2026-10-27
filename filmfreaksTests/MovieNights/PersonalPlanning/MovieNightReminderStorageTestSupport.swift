import Foundation
import Testing
@testable import filmfreaks

@MainActor
final class ReminderStorageAdmission: MovieNightReminderAdmission {
    let key: MovieNightReminderKey
    let source: MovieNightCalendarSource
    var isCurrent = true

    init(key: MovieNightReminderKey, event: MovieNightEvent) throws {
        self.key = key
        source = try MovieNightCalendarSource(event: event, groupName: "Club")
    }
}

@MainActor
final class ReminderStoragePersistence: MovieNightReminderPersistence {
    var data: Data?
    var failLoad = false
    var failSave = false
    var failReadAfterSave = false
    var mismatchReadAfterSave = false
    private var pendingReadFailure = false
    private var pendingReadMismatch = false
    private(set) var writes = 0

    func load() throws -> Data? {
        if failLoad || pendingReadFailure {
            pendingReadFailure = false
            throw MovieNightReminderPersistenceError.unavailable
        }
        if pendingReadMismatch {
            pendingReadMismatch = false
            return Data("mismatched read-back".utf8)
        }
        return data
    }

    func save(_ data: Data) throws {
        guard !failSave else { throw MovieNightReminderPersistenceError.unavailable }
        self.data = data
        writes += 1
        pendingReadFailure = failReadAfterSave
        pendingReadMismatch = mismatchReadAfterSave
    }
}

@MainActor
struct ReminderStorageFixture {
    let now = Date(timeIntervalSince1970: 1_790_000_000)
    let key: MovieNightReminderKey
    let event: MovieNightEvent
    let source: MovieNightReminderSource
    let admission: ReminderStorageAdmission

    init(group: String = "reminder-club", member: UUID = UUID(), eventID: UUID = UUID()) throws {
        key = MovieNightReminderKey(groupID: group, memberID: member, eventID: eventID)
        var event = MovieNightEvent(id: eventID, groupId: group,
            proposedStart: now.addingTimeInterval(7 * 86_400), createdAt: now,
            updatedAt: now, proposerUserId: member, proposerName: "Alex")
        event.schedulingPayload = try MovieNightPlanningPayload(MovieNightSchedulingState(
            kind: .established, term: event.termIdentity(), operationID: UUID(),
            memberID: member, memberName: "Alex", changedAt: now))
        self.event = event
        source = .available(MovieNightReminderSourceFacts(event: event, responses: [],
            memberIDs: [member], groupName: "Club", memberName: "Alex"))
        admission = try ReminderStorageAdmission(key: key, event: event)
    }

    func command(_ lead: MovieNightReminderLeadTime = .thirtyMinutes,
                 operationID: UUID = UUID()) -> MovieNightReminderCommand {
        MovieNightReminderCommand(operationID: operationID, key: key, leadTime: lead)
    }
}

@MainActor
func expectReminderStorageError(_ expected: MovieNightReminderPersistenceError,
                                operation: @MainActor () async throws -> Void) async {
    do {
        try await operation()
        Issue.record("Expected a rejected reminder transaction")
    } catch {
        #expect(error as? MovieNightReminderPersistenceError == expected)
    }
}
