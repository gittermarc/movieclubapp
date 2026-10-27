import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderOriginIntegrityTests {
    @Test func historicalAcknowledgementCannotBecomeItsOwnChoiceOrigin() async throws {
        let fixture = try ReminderStorageFixture()
        let persistence = ReminderStoragePersistence()
        let store = MovieNightReminderPreferenceStore(persistence: persistence)
        let firstCommand = fixture.command(.thirtyMinutes)
        let unchangedCommand = fixture.command(.thirtyMinutes)
        let currentCommand = fixture.command(.twoHours)
        _ = try await store.set(firstCommand, admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        _ = try await store.set(unchangedCommand, admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        _ = try await store.set(currentCommand, admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        let bytes = try #require(persistence.data)
        var root = try #require(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        var operations = try #require(root["operations"] as? [[String: Any]])
        let index = try #require(operations.firstIndex { operation in
            let command = operation["command"] as? [String: Any]
            return command?["operationID"] as? String == firstCommand.operationID.uuidString
        })
        // The old origin now points at an unchanged-value acknowledgement. The
        // current choice remains intact; only the historical origin is damaged.
        // Equal keys, leads and generations alone must not accept this cycle.
        operations[index]["choiceID"] = unchangedCommand.operationID.uuidString
        root["operations"] = operations
        let damaged = try JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])
        persistence.data = damaged
        let writes = persistence.writes
        #expect(throws: MovieNightReminderPersistenceError.unreadable) { try store.snapshot() }
        await expectReminderStorageError(.unreadable) {
            _ = try await store.set(fixture.command(.twentyFourHours), admission: fixture.admission,
                source: fixture.source, now: fixture.now)
        }
        #expect(persistence.data == damaged)
        #expect(persistence.writes == writes)
    }
}
