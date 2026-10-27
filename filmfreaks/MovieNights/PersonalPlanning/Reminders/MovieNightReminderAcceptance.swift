import Foundation

/// Acknowledges the original durable personal operation. It is not a delivery
/// receipt and grants no new right to mutate or schedule after a context change.
nonisolated struct MovieNightReminderAcceptance: Codable, Equatable, Sendable {
    var schemaVersion: Int = 1
    let command: MovieNightReminderCommand
    let choiceID: UUID
    let generation: UInt64
    let acceptedAt: Date

    func validate() throws {
        guard schemaVersion == 1, command.key.isValid, generation > 0,
              acceptedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw MovieNightReminderPersistenceError.unreadable
        }
    }
}
