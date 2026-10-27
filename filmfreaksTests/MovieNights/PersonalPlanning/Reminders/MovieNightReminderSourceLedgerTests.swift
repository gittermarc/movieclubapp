import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderSourceLedgerTests {
    private typealias Support = MovieNightReminderPlannerTestSupport

    @Test func missingLedgerIsReadOnlyAndDoesNotInventAnAccountIdentity() throws {
        let persistence = ReminderStoragePersistence()
        let ledger = MovieNightReminderSourceLedger(persistence: persistence)
        let value = try ledger.read()
        #expect(!value.requiresFreshValidation)
        #expect(value.validatedKeys.isEmpty)
        #expect(value.checkpoints.isEmpty)
        #expect(persistence.writes == 0)
        #expect(persistence.data == nil)
    }

    @Test func checkpointAndAccountPauseSurviveRestartWithoutTransferringWishes() throws {
        let persistence = ReminderStoragePersistence()
        let ledger = MovieNightReminderSourceLedger(persistence: persistence)
        let checkpoint = try makeCheckpoint()
        try ledger.update { $0.checkpoints = [checkpoint] }
        let confirmed = try ledger.read()
        #expect(confirmed.checkpoints == [checkpoint])
        #expect(confirmed.permits(checkpoint.key))
        try ledger.suspendForAccountChange()
        let restarted = MovieNightReminderSourceLedger(persistence: persistence)
        let paused = try restarted.read()
        #expect(paused.requiresFreshValidation)
        #expect(!paused.permits(checkpoint.key))
        #expect(paused.checkpoints == [checkpoint])
        try restarted.update { $0.validatedKeys = [checkpoint.key] }
        let validated = try restarted.read()
        #expect(validated.permits(checkpoint.key))
        let other = MovieNightReminderKey(groupID: checkpoint.key.groupID,
            memberID: UUID(), eventID: checkpoint.key.eventID)
        #expect(!validated.permits(other))
        #expect(validated.checkpoints == [checkpoint])
    }

    @Test func unchangedLedgerDoesNotWriteAgain() throws {
        let persistence = ReminderStoragePersistence()
        let ledger = MovieNightReminderSourceLedger(persistence: persistence)
        try ledger.suspendForAccountChange()
        let firstWrites = persistence.writes
        try ledger.suspendForAccountChange()
        try ledger.update { _ in }
        #expect(persistence.writes == firstWrites)
    }

    @Test(arguments: ["schema", "top", "checkpoint", "key", "evidence", "term", "message"])
    func unknownDataIsPreservedAndNeverOverwritten(field: String) throws {
        let persistence = ReminderStoragePersistence()
        let ledger = MovieNightReminderSourceLedger(persistence: persistence)
        let checkpoint = try makeCheckpoint()
        try ledger.update { $0.checkpoints = [checkpoint] }
        let data = try #require(persistence.data)
        var root = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        if field == "schema" {
            root["schemaVersion"] = 77
        } else if field == "top" {
            root["future"] = true
        } else {
            var entries = try #require(root["checkpoints"] as? [[String: Any]])
            var entry = try #require(entries.first)
            if field == "checkpoint" {
                entry["future"] = true
            } else if field == "key" {
                var key = try #require(entry["key"] as? [String: Any])
                key["future"] = true
                entry["key"] = key
            } else {
                var evidence = try #require(entry["evidence"] as? [String: Any])
                if field == "evidence" {
                    evidence["future"] = true
                } else {
                    var nested = try #require(evidence[field] as? [String: Any])
                    nested["future"] = true
                    evidence[field] = nested
                }
                entry["evidence"] = evidence
            }
            entries[0] = entry
            root["checkpoints"] = entries
        }
        let damaged = try JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])
        persistence.data = damaged
        let writes = persistence.writes
        #expect(throws: MovieNightReminderPersistenceError.unreadable) {
            _ = try ledger.read()
        }
        #expect(throws: MovieNightReminderPersistenceError.unreadable) {
            try ledger.suspendForAccountChange()
        }
        #expect(persistence.data == damaged)
        #expect(persistence.writes == writes)
    }

    @Test func writeAndReadBackFailuresAreNotConfirmed() throws {
        let persistence = ReminderStoragePersistence()
        let ledger = MovieNightReminderSourceLedger(persistence: persistence)
        persistence.failSave = true
        #expect(throws: MovieNightReminderPersistenceError.unavailable) {
            try ledger.suspendForAccountChange()
        }
        #expect(persistence.data == nil)
        persistence.failSave = false
        persistence.failReadAfterSave = true
        #expect(throws: MovieNightReminderPersistenceError.unavailable) {
            try ledger.suspendForAccountChange()
        }
        persistence.failReadAfterSave = false
        let actual = try ledger.read()
        #expect(actual.requiresFreshValidation)
        #expect(actual.validatedKeys.isEmpty)
        let writes = persistence.writes
        try ledger.suspendForAccountChange()
        #expect(persistence.writes == writes)
    }

    private func makeCheckpoint() throws -> MovieNightReminderSourceCheckpoint {
        let event = try Support.established(Support.event())
        let plan = try Support.plan(Support.choice(event), source: Support.source(event))
        let choice = try #require(plan.choices.first)
        return MovieNightReminderSourceCheckpoint(key: choice.key, choiceID: choice.choiceID,
            evidence: try #require(choice.evidence))
    }
}
