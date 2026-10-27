import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderPersistenceTests {
    @Test func failedInitialReadCannotBecomeAnEmptyWritableStore() async throws {
        let fixture = try ReminderStorageFixture()
        let persistence = ReminderStoragePersistence()
        persistence.data = Data("unreadable existing bytes".utf8)
        persistence.failLoad = true
        let store = MovieNightReminderPreferenceStore(persistence: persistence)
        await expectReminderStorageError(.unavailable) {
            _ = try await store.set(fixture.command(), admission: fixture.admission,
                source: fixture.source, now: fixture.now)
        }
        #expect(persistence.writes == 0)
        #expect(persistence.data == Data("unreadable existing bytes".utf8))
        persistence.failLoad = false
        #expect(throws: MovieNightReminderPersistenceError.unreadable) { try store.snapshot() }
    }

    @Test func failedWriteDoesNotPublishAChangedPreference() async throws {
        let fixture = try ReminderStorageFixture()
        let persistence = ReminderStoragePersistence()
        let store = MovieNightReminderPreferenceStore(persistence: persistence)
        _ = try await store.set(fixture.command(), admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        let original = try store.snapshot()
        let bytes = persistence.data
        persistence.failSave = true
        await expectReminderStorageError(.unavailable) {
            _ = try await store.set(fixture.command(.twoHours), admission: fixture.admission,
                source: fixture.source, now: fixture.now)
        }
        #expect(try store.snapshot() == original)
        #expect(persistence.data == bytes)
    }

    @Test(arguments: [false, true])
    func durableWriteWithFailedReadBackIsRecoveredByIdempotentRetry(mismatch: Bool) async throws {
        let fixture = try ReminderStorageFixture()
        let persistence = ReminderStoragePersistence()
        persistence.failReadAfterSave = !mismatch
        persistence.mismatchReadAfterSave = mismatch
        let store = MovieNightReminderPreferenceStore(persistence: persistence)
        let command = fixture.command()
        await expectReminderStorageError(mismatch ? .verificationFailed : .unavailable) {
            _ = try await store.set(command, admission: fixture.admission,
                source: fixture.source, now: fixture.now)
        }
        #expect(persistence.writes == 1)
        fixture.admission.isCurrent = false
        let retry = try await store.set(command, admission: fixture.admission,
            source: .unresolved(.temporary), now: fixture.now)
        #expect(retry.command == command)
        #expect(retry.choiceID == command.operationID)
        #expect(persistence.writes == 1)
        #expect(try store.snapshot().first?.generation == retry.generation)
    }

    @Test func failedReconciliationCannotReturnRequestsBeforeEvidenceIsDurable() async throws {
        let fixture = try ReminderStorageFixture()
        let persistence = ReminderStoragePersistence()
        let store = MovieNightReminderPreferenceStore(persistence: persistence)
        _ = try await store.set(fixture.command(), admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        let before = try store.snapshot()
        persistence.failSave = true
        await expectReminderStorageError(.unavailable) {
            _ = try await store.reconcile(sources: [fixture.key: fixture.source], now: fixture.now)
        }
        #expect(try store.snapshot() == before)
        persistence.failSave = false
        persistence.failReadAfterSave = true
        await expectReminderStorageError(.unavailable) {
            _ = try await store.reconcile(sources: [fixture.key: fixture.source], now: fixture.now)
        }
        persistence.failReadAfterSave = false
        let durable = try store.snapshot()
        let recovered = try await store.reconcile(sources: [fixture.key: fixture.source], now: fixture.now)
        let previousChoice = try #require(before.first)
        #expect(recovered.choices == durable)
        #expect(recovered.requests.count == 1)
        #expect(recovered.choices.first?.generation == previousChoice.generation + 1)
    }

    @Test(arguments: ["corrupt", "future-root", "future-choice", "future-evidence",
        "future-receipt", "unknown-root", "unknown-choice", "unknown-key",
        "unknown-evidence", "unknown-term", "unknown-message", "unknown-command",
        "duplicate-choice", "duplicate-operation", "terminal-evidence-no-end",
        "terminal-evidence-wrong-end", "terminal-end-no-evidence", "disabled-nonoff"])
    func unknownOrDamagedContentsArePreservedWithoutWrites(kind: String) async throws {
        let fixture = try ReminderStorageFixture()
        let seed = ReminderStoragePersistence()
        let seededStore = MovieNightReminderPreferenceStore(persistence: seed)
        _ = try await seededStore.set(fixture.command(), admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        _ = try await seededStore.reconcile(sources: [fixture.key: fixture.source], now: fixture.now)
        let bytes = try damaged(kind, data: #require(seed.data))
        let persistence = ReminderStoragePersistence()
        persistence.data = bytes
        let store = MovieNightReminderPreferenceStore(persistence: persistence)
        #expect(throws: MovieNightReminderPersistenceError.unreadable) { try store.snapshot() }
        await expectReminderStorageError(.unreadable) {
            _ = try await store.set(fixture.command(.twoHours), admission: fixture.admission,
                source: fixture.source, now: fixture.now)
        }
        await expectReminderStorageError(.unreadable) {
            _ = try await store.reconcile(sources: [fixture.key: fixture.source], now: fixture.now)
        }
        #expect(persistence.writes == 0)
        #expect(persistence.data == bytes)
    }

    @Test func absentReadAndBlockedRuntimeNeverCreateDirectories() throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let persistence = MovieNightReminderFilePersistence(rootURL: root)
        #expect(try persistence.load() == nil)
        #expect(!FileManager.default.fileExists(atPath: root.path))
        let blocked = MovieNightReminderFilePersistence(rootURL: root, allowsAccess: { false })
        #expect(throws: MovieNightReminderPersistenceError.unavailable) { try blocked.load() }
        #expect(throws: MovieNightReminderPersistenceError.unavailable) { try blocked.save(Data()) }
        #expect(!FileManager.default.fileExists(atPath: root.path))
        #expect(persistence.fileURL.lastPathComponent == "reminderPreferences-v1.json")
    }

    @Test func actualPreferenceFileRetainsCalendarHistoryAndSourceValues() async throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let history = MovieNightCalendarFileHistoryPersistence(rootURL: root)
        let originalCalendarBytes = Data("existing-calendar-history-kept-byte-for-byte".utf8)
        try history.save(originalCalendarBytes)
        let fixture = try ReminderStorageFixture()
        let originalSource = fixture.source
        let persistence = MovieNightReminderFilePersistence(rootURL: root)
        let store = MovieNightReminderPreferenceStore(persistence: persistence)
        _ = try await store.set(fixture.command(), admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        let plan = try await store.reconcile(sources: [fixture.key: fixture.source], now: fixture.now)
        let restarted = MovieNightReminderPreferenceStore(persistence: MovieNightReminderFilePersistence(rootURL: root))
        #expect(try restarted.snapshot() == plan.choices)
        #expect(try history.load() == originalCalendarBytes)
        #expect(fixture.source == originalSource)
        #expect(fixture.admission.source.event == fixture.event)
        #expect(history.fileURL != persistence.fileURL)
    }

    private func temporaryRoot() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("reminder-preference-tests-\(UUID())")
    }

    private func damaged(_ kind: String, data: Data) throws -> Data {
        if kind == "corrupt" { return Data("{broken-json".utf8) }
        var root = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var choices = try #require(root["choices"] as? [[String: Any]])
        var operations = try #require(root["operations"] as? [[String: Any]])
        var choice = try #require(choices.first)
        var evidence = try #require(choice["evidence"] as? [String: Any])
        switch kind {
        case "future-root": root["schemaVersion"] = 999
        case "future-choice": choice["schemaVersion"] = 999
        case "future-evidence": evidence["schemaVersion"] = 999
        case "future-receipt": operations[0]["schemaVersion"] = 999
        case "unknown-root": root["newFeature"] = true
        case "unknown-choice": choice["newFeature"] = true
        case "unknown-key":
            var key = try #require(choice["key"] as? [String: Any])
            key["newFeature"] = true
            choice["key"] = key
        case "unknown-evidence": evidence["newFeature"] = true
        case "unknown-term":
            var term = try #require(evidence["term"] as? [String: Any])
            term["newFeature"] = true
            evidence["term"] = term
        case "unknown-message":
            var message = try #require(evidence["message"] as? [String: Any])
            message["newFeature"] = true
            evidence["message"] = message
        case "unknown-command":
            var command = try #require(operations[0]["command"] as? [String: Any])
            command["newFeature"] = true
            operations[0]["command"] = command
        case "terminal-evidence-no-end": evidence["state"] = "removed"
        case "terminal-evidence-wrong-end":
            evidence["state"] = "removed"
            choice["endReason"] = "cancelled"
        case "terminal-end-no-evidence": choice["endReason"] = "removed"
        case "disabled-nonoff": choice["endReason"] = "disabled"
        default: break
        }
        choice["evidence"] = evidence
        if kind == "terminal-end-no-evidence" { choice.removeValue(forKey: "evidence") }
        choices[0] = choice
        if kind == "duplicate-choice" { choices.append(choice) }
        if kind == "duplicate-operation" { operations.append(operations[0]) }
        root["choices"] = choices
        root["operations"] = operations
        return try JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])
    }
}
