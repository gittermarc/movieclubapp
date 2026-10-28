import Foundation

/// Only the actual system identifier and the strict personal payload form an
/// opening origin. Display text and rating reviewer IDs have no authority.
nonisolated struct MovieNightReminderOpeningContext: Equatable, Sendable {
    let requestID: String
    let payload: MovieNightReminderPayload

    init?(requestID: String, payload: MovieNightReminderPayload) {
        guard (try? payload.validate()) != nil, requestID == payload.requestID else { return nil }
        self.requestID = requestID
        self.payload = payload
    }

    /// A stable OS slot is reused across revisions, so deduplicating only its
    /// identifier would discard a later legitimate opening action.
    var deliveryIdentity: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        // Construction has already validated this finite, closed value model.
        let encoded = (try? encoder.encode(payload))?.base64EncodedString() ?? "invalid"
        return requestID + ":" + encoded
    }
}

nonisolated enum MovieNightReminderOpeningCheck: Equatable, Sendable {
    case ready
    case waitingForLocalStore
    case profileRequired(String)
    case obsolete(String)
    case temporarilyUnavailable(String)

    var permitsOpening: Bool { self == .ready }

    var message: String? {
        switch self {
        case .ready, .waitingForLocalStore: return nil
        case .profileRequired(let value), .obsolete(let value), .temporarilyUnavailable(let value): return value
        }
    }
}
