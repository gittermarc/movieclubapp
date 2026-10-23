import Foundation

nonisolated struct RatingDraftCatalogSnapshot: Equatable, Sendable {
    nonisolated enum Status: Equatable, Sendable {
        case unavailable
        case loading
        case loaded
        case partial
        case failed
    }

    let scope: RatingDraftCatalogScope?
    let requestID: UUID
    let storeRevision: UInt64
    let status: Status
    let summaries: [RatingDraftSummary]

    static func unavailable(requestID: UUID) -> Self {
        Self(scope: nil, requestID: requestID, storeRevision: 0, status: .unavailable, summaries: [])
    }
}
