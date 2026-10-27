import Foundation

nonisolated enum MovieNightReminderSystemPhase: String, Equatable, Sendable {
    case idle, reconciling, synchronized, blocked, failed
}

/// System acceptance and a subsequent pending read are independent evidence.
/// Neither is a delivery guarantee. Errors survive automatic repair in this run.
nonisolated struct MovieNightReminderSystemState: Equatable, Sendable {
    var phase: MovieNightReminderSystemPhase = .idle
    var authorization: MovieNightNotificationAuthorization?
    var plan: MovieNightReminderPlan?
    var successfulAdds: [MovieNightReminderDeliveryReceipt] = []
    var confirmedPending: [MovieNightReminderRequest] = []
    var pendingObservedAt: Date?
    var issues: [String] = []

    var isBlocked: Bool { phase == .blocked || phase == .failed }
}
