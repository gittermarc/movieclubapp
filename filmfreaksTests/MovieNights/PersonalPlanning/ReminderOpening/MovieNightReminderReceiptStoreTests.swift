import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderReceiptStoreTests {
    private typealias Support = MovieNightReminderPlannerTestSupport

    private func plan() throws -> MovieNightReminderPlan {
        let event = try Support.established(Support.event())
        return try Support.plan(Support.choice(event), source: Support.source(event))
    }

    @Test func actualSystemAcceptanceIsDurableAcrossOwnerRestart() async throws {
        let plan = try plan()
        let persistence = MovieNightReminderMemoryPersistence()
        let receipts = MovieNightReminderReceiptStore(persistence: persistence)
        let client = MovieNightReminderSystemFake()
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now },
            didAccept: { try receipts.record($0) })
        engine.request(prepare: { _ in plan })
        await engine.waitUntilIdle()
        let restarted = MovieNightReminderReceiptStore(persistence: persistence)
        let stored = try restarted.snapshot()
        #expect(stored.count == 1)
        #expect(stored.first?.payload == plan.requests.first?.payload)
        #expect(stored.first?.requestID == plan.requests.first?.id)
        #expect(stored.first?.confirmedAt == Support.now)
    }

    @Test func pendingObservationAloneCannotInventAConfirmedAcceptance() async throws {
        let plan = try plan()
        let request = try #require(plan.requests.first)
        let receipts = MovieNightReminderReceiptStore(persistence: MovieNightReminderMemoryPersistence())
        let client = MovieNightReminderSystemFake()
        client.pendingValues[request.id] = MovieNightNotificationPending(id: request.id, request: request)
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now },
            didAccept: { try receipts.record($0) })
        engine.request(prepare: { _ in plan })
        await engine.waitUntilIdle()
        let stored = try receipts.snapshot()
        #expect(stored.isEmpty)
        #expect(client.addCount == 0)
    }

    @Test func failedReceiptWriteDoesNotTurnActualSystemAcceptanceIntoARollback() async throws {
        let plan = try plan()
        let persistence = ReminderStoragePersistence()
        persistence.failSave = true
        let receipts = MovieNightReminderReceiptStore(persistence: persistence)
        let client = MovieNightReminderSystemFake()
        let engine = MovieNightReminderReconciler(client: client, now: { Support.now },
            didAccept: { try receipts.record($0) })
        engine.request(prepare: { _ in plan })
        await engine.waitUntilIdle()
        let stored = try receipts.snapshot()
        #expect(stored.isEmpty)
        #expect(client.pendingValues.count == 1)
        #expect(engine.state.successfulAdds.count == 1)
        #expect(engine.state.issues.contains { $0.contains("persönlicher Beleg") })
    }

    @Test(arguments: ["root", "receipt", "future", "duplicate"])
    func unknownAndConflictingReceiptFilesStayUnmodified(kind: String) throws {
        let plan = try plan()
        let request = try #require(plan.requests.first)
        let receipt = MovieNightReminderDeliveryReceipt(requestID: request.id,
            payload: request.payload, confirmedAt: Support.now)
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(receipt)) as? [String: Any])
        var envelope: [String: Any] = ["schemaVersion": 1, "receipts": [object]]
        switch kind {
        case "root": envelope["newField"] = true
        case "receipt":
            object["newField"] = true
            envelope["receipts"] = [object]
        case "future": envelope["schemaVersion"] = 2
        default: envelope["receipts"] = [object, object]
        }
        let persistence = ReminderStoragePersistence()
        let original = try JSONSerialization.data(withJSONObject: envelope)
        persistence.data = original
        let receipts = MovieNightReminderReceiptStore(persistence: persistence)
        #expect(throws: MovieNightReminderPersistenceError.unreadable) { try receipts.record(receipt) }
        #expect(persistence.data == original)
        #expect(persistence.writes == 0)
    }

    @Test func receiptReadbackFailureIsNotPublishedAsConfirmedLocalProof() throws {
        let plan = try plan()
        let request = try #require(plan.requests.first)
        let persistence = ReminderStoragePersistence()
        persistence.mismatchReadAfterSave = true
        let receipts = MovieNightReminderReceiptStore(persistence: persistence)
        let receipt = MovieNightReminderDeliveryReceipt(requestID: request.id,
            payload: request.payload, confirmedAt: Support.now)
        #expect(throws: MovieNightReminderPersistenceError.verificationFailed) { try receipts.record(receipt) }
        persistence.mismatchReadAfterSave = false
        let recovered = try receipts.snapshot()
        #expect(recovered == [receipt])
    }
}
