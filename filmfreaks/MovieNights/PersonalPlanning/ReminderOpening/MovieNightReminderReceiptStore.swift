import Foundation

/// System acceptance survives process death independently of wishes and source
/// checkpoints. A read or read-back failure never becomes an empty success.
@MainActor
final class MovieNightReminderReceiptStore {
    private let persistence: any MovieNightReminderPersistence

    init(persistence: any MovieNightReminderPersistence) { self.persistence = persistence }

    func snapshot() throws -> [MovieNightReminderDeliveryReceipt] {
        try read().receipts
    }

    func record(_ receipt: MovieNightReminderDeliveryReceipt) throws {
        _ = try MovieNightReminderDeliveryReceipt.decode(JSONEncoder().encode(receipt))
        var value = try read()
        value.receipts.removeAll { $0.requestID == receipt.requestID }
        value.receipts.append(receipt)
        value.receipts.sort { $0.requestID < $1.requestID }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(value)
        try persistence.save(data)
        guard try persistence.load() == data else {
            throw MovieNightReminderPersistenceError.verificationFailed
        }
    }

    private func read() throws -> Envelope {
        guard let data = try persistence.load() else { return Envelope() }
        do {
            let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            guard let object, Set(object.keys) == Set(["schemaVersion", "receipts"]),
                  let items = object["receipts"] as? [[String: Any]] else {
                throw MovieNightReminderPersistenceError.unreadable
            }
            // The dedicated strict decoder validates every nested envelope.
            for item in items {
                _ = try MovieNightReminderDeliveryReceipt.decode(JSONSerialization.data(withJSONObject: item))
            }
            let value = try JSONDecoder().decode(Envelope.self, from: data)
            guard value.schemaVersion == 1,
                  Set(value.receipts.map(\.requestID)).count == value.receipts.count else {
                throw MovieNightReminderPersistenceError.unreadable
            }
            return value
        } catch { throw MovieNightReminderPersistenceError.unreadable }
    }

    private nonisolated struct Envelope: Codable {
        var schemaVersion = 1
        var receipts: [MovieNightReminderDeliveryReceipt] = []
    }
}
