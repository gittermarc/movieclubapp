import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderPreferenceStoreTests {
    @Test func persistedChoiceAndPlanSurviveRestartWithoutAnotherOptIn() async throws {
        let fixture = try ReminderStorageFixture()
        let persistence = ReminderStoragePersistence()
        let store = MovieNightReminderPreferenceStore(persistence: persistence)
        let command = fixture.command(.twoHours)
        let accepted = try await store.set(command, admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        let first = try await store.reconcile(sources: [fixture.key: fixture.source], now: fixture.now)
        let restarted = MovieNightReminderPreferenceStore(persistence: persistence)
        let second = try await restarted.reconcile(sources: [fixture.key: fixture.source], now: fixture.now)
        #expect(accepted.choiceID == command.operationID)
        #expect(first == second)
        #expect(second.requests.count == 1)
        #expect(second.requests.first?.payload.recipientID == fixture.key.memberID)
        #expect(second.choices.first?.leadTime == .twoHours)
        #expect(try restarted.snapshot() == first.choices)
    }

    @Test func unchangedChoiceAndIdenticalRetryKeepOriginalGeneration() async throws {
        let fixture = try ReminderStorageFixture()
        let persistence = ReminderStoragePersistence()
        let store = MovieNightReminderPreferenceStore(persistence: persistence)
        let firstCommand = fixture.command()
        let original = try await store.set(firstCommand, admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        let unchanged = try await store.set(fixture.command(), admission: fixture.admission,
            source: fixture.source, now: fixture.now.addingTimeInterval(1))
        #expect(unchanged.choiceID == original.choiceID)
        #expect(unchanged.generation == original.generation)
        let writes = persistence.writes
        fixture.admission.isCurrent = false
        let retry = try await store.set(firstCommand, admission: fixture.admission,
            source: .unresolved(.notLoaded), now: fixture.now.addingTimeInterval(2))
        #expect(retry == original)
        #expect(persistence.writes == writes)
        #expect(try store.snapshot().first?.choiceID == original.choiceID)
    }

    @Test func changedValuesAndAToBToANeverReusePreviousChoiceOrGeneration() async throws {
        let fixture = try ReminderStorageFixture()
        let store = MovieNightReminderPreferenceStore(persistence: ReminderStoragePersistence())
        let first = try await store.set(fixture.command(.thirtyMinutes), admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        let middle = try await store.set(fixture.command(.twoHours), admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        let last = try await store.set(fixture.command(.thirtyMinutes), admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        #expect(first.choiceID != middle.choiceID)
        #expect(first.choiceID != last.choiceID)
        #expect(first.generation < middle.generation)
        #expect(middle.generation < last.generation)
        #expect(try store.snapshot().count == 1)
    }

    @Test func retryOfOlderOperationDoesNotOverwriteLaterSelection() async throws {
        let fixture = try ReminderStorageFixture()
        let persistence = ReminderStoragePersistence()
        let store = MovieNightReminderPreferenceStore(persistence: persistence)
        let oldCommand = fixture.command(.thirtyMinutes)
        let old = try await store.set(oldCommand, admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        let current = try await store.set(fixture.command(.twoHours), admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        let writes = persistence.writes
        fixture.admission.isCurrent = false
        let retry = try await store.set(oldCommand, admission: fixture.admission,
            source: .unresolved(.temporary), now: fixture.now)
        #expect(retry == old)
        #expect(persistence.writes == writes)
        #expect(try store.snapshot().first?.choiceID == current.choiceID)
        #expect(try store.snapshot().first?.leadTime == .twoHours)
        await expectReminderStorageError(.operationConflict) {
            _ = try await store.set(fixture.command(.off, operationID: oldCommand.operationID),
                admission: fixture.admission, source: fixture.source, now: fixture.now)
        }
    }

    @Test func allNewOperationsRequireCurrentExactPersonalAdmission() async throws {
        let fixture = try ReminderStorageFixture()
        let persistence = ReminderStoragePersistence()
        let store = MovieNightReminderPreferenceStore(persistence: persistence)
        let command = fixture.command()
        fixture.admission.isCurrent = false
        await expectReminderStorageError(.invalidAdmission) {
            _ = try await store.set(command, admission: fixture.admission, source: fixture.source, now: fixture.now)
        }
        fixture.admission.isCurrent = true
        let other = try ReminderStorageFixture()
        await expectReminderStorageError(.invalidAdmission) {
            _ = try await store.set(command, admission: other.admission, source: fixture.source, now: fixture.now)
        }
        await expectReminderStorageError(.invalidAdmission) {
            _ = try await store.set(command, admission: fixture.admission, source: .unresolved(.partial), now: fixture.now)
        }
        await expectReminderStorageError(.invalidAdmission) {
            _ = try await store.set(command, admission: fixture.admission, source: other.source, now: fixture.now)
        }
        #expect(persistence.writes == 0)
        #expect(try store.snapshot().isEmpty)
    }

    @Test func offTerminatesAndExplicitReactivationCreatesNewChoice() async throws {
        let fixture = try ReminderStorageFixture()
        let store = MovieNightReminderPreferenceStore(persistence: ReminderStoragePersistence())
        let enabled = try await store.set(fixture.command(), admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        let offCommand = fixture.command(.off)
        let disabled = try await store.set(offCommand, admission: fixture.admission,
            source: .unresolved(.temporary), now: fixture.now)
        let repeated = try await store.set(fixture.command(.off), admission: fixture.admission,
            source: .unresolved(.temporary), now: fixture.now)
        #expect(disabled.generation > enabled.generation)
        #expect(repeated.generation == disabled.generation)
        #expect(repeated.choiceID == disabled.choiceID)
        let paused = try await store.reconcile(sources: [fixture.key: fixture.source], now: fixture.now)
        #expect(paused.requests.isEmpty)
        #expect(paused.choices.first?.endReason == .disabled)
        let reactivated = try await store.set(fixture.command(), admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        #expect(reactivated.choiceID != enabled.choiceID)
        #expect(reactivated.generation > disabled.generation)
        #expect(try store.snapshot().first?.endReason == nil)
    }

    @Test func sameNamesInDifferentGroupsAndProfilesRemainSeparateAcrossWindows() async throws {
        let first = try ReminderStorageFixture(group: "A")
        let second = try ReminderStorageFixture(group: "A", eventID: first.key.eventID)
        let third = try ReminderStorageFixture(group: "B", member: first.key.memberID, eventID: first.key.eventID)
        let persistence = ReminderStoragePersistence()
        let store = MovieNightReminderPreferenceStore(persistence: persistence)
        let one = Task { @MainActor in
            try await store.set(first.command(), admission: first.admission, source: first.source, now: first.now)
        }
        let two = Task { @MainActor in
            try await store.set(second.command(.twoHours), admission: second.admission, source: second.source, now: second.now)
        }
        let three = Task { @MainActor in
            try await store.set(third.command(.twentyFourHours), admission: third.admission, source: third.source, now: third.now)
        }
        _ = try await one.value
        _ = try await two.value
        _ = try await three.value
        let restarted = MovieNightReminderPreferenceStore(persistence: persistence)
        let choices = try restarted.snapshot()
        #expect(choices.count == 3)
        #expect(Set(choices.map(\.key)) == Set([first.key, second.key, third.key]))
        #expect(choices.allSatisfy { $0.memberName == "Alex" })
        let plan = try await restarted.reconcile(sources: [first.key: first.source,
            second.key: second.source, third.key: third.source], now: first.now)
        #expect(plan.requests.count == 3)
        #expect(Set(plan.requests.map(\.id)).count == 3)
    }

    @Test func concurrentChangesOfSameKeyAreSerializedWithoutLostGenerations() async throws {
        let fixture = try ReminderStorageFixture()
        let store = MovieNightReminderPreferenceStore(persistence: ReminderStoragePersistence())
        let one = Task { @MainActor in
            try await store.set(fixture.command(), admission: fixture.admission, source: fixture.source, now: fixture.now)
        }
        let two = Task { @MainActor in
            try await store.set(fixture.command(.twoHours), admission: fixture.admission,
                source: fixture.source, now: fixture.now)
        }
        let firstReceipt = try await one.value
        let secondReceipt = try await two.value
        let receipts = [firstReceipt, secondReceipt]
        #expect(Set(receipts.map(\.generation)) == Set([UInt64(1), UInt64(2)]))
        let latest = try #require(receipts.max { $0.generation < $1.generation })
        #expect(try store.snapshot().first?.choiceID == latest.choiceID)
        #expect(try store.snapshot().count == 1)
    }

    @Test func terminalRemovalSurvivesRestartAndReinsertionNeedsFreshExplicitOperation() async throws {
        let fixture = try ReminderStorageFixture()
        let persistence = ReminderStoragePersistence()
        let store = MovieNightReminderPreferenceStore(persistence: persistence)
        let original = try await store.set(fixture.command(), admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        let removed = try await store.reconcile(sources: [fixture.key: .removed], now: fixture.now)
        #expect(removed.choices.first?.endReason == .removed)
        let restarted = MovieNightReminderPreferenceStore(persistence: persistence)
        let reinserted = try await restarted.reconcile(sources: [fixture.key: fixture.source], now: fixture.now)
        #expect(reinserted.requests.isEmpty)
        #expect(reinserted.choices == removed.choices)
        let renewed = try await restarted.set(fixture.command(), admission: fixture.admission,
            source: fixture.source, now: fixture.now)
        let removedChoice = try #require(removed.choices.first)
        #expect(renewed.choiceID != original.choiceID)
        #expect(renewed.generation > removedChoice.generation)
        #expect(try restarted.snapshot().first?.endReason == nil)
    }

    @Test func selectingOneProfileDoesNotTransferOrDeleteAnotherProfilesWish() async throws {
        let first = try ReminderStorageFixture(group: "A")
        let second = try ReminderStorageFixture(group: "B")
        let store = MovieNightReminderPreferenceStore(persistence: ReminderStoragePersistence())
        let original = try await store.set(first.command(.twoHours), admission: first.admission,
            source: first.source, now: first.now)
        first.admission.isCurrent = false
        _ = try await store.set(second.command(), admission: second.admission,
            source: second.source, now: second.now)
        let plan = try await store.reconcile(sources: [second.key: second.source], now: second.now)
        let retained = try #require(plan.choices.first { $0.key == first.key })
        #expect(retained.choiceID == original.choiceID)
        #expect(retained.key.memberID == first.key.memberID)
        #expect(retained.leadTime == .twoHours)
        #expect(retained.endReason == nil)
        #expect(retained.evidence?.state == .notLoaded)
        #expect(plan.requests.count == 1)
        #expect(plan.requests.first?.payload.recipientID == second.key.memberID)
    }
}
