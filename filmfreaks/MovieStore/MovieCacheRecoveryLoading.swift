import Foundation

/// A full read owns its checkpoint. Merely inspecting a result never advances sync.
struct MovieCacheRecoverySnapshot {
    let entries: [CloudMovieEntry]
    let ratings: MovieStoreCloudRatingSnapshot
    let checkpoint: MovieCacheRecoveryCheckpoint?

    init(
        entries: [CloudMovieEntry], ratings: MovieStoreCloudRatingSnapshot,
        checkpoint: MovieCacheRecoveryCheckpoint? = nil
    ) {
        self.entries = entries
        self.ratings = ratings
        self.checkpoint = checkpoint
    }
}

struct MovieCacheRecoveryTokenUpdate: Codable, Equatable {
    let key: String
    let originalData: Data?
    let replacementData: Data?
}

struct MovieCacheRecoveryCheckpoint: Codable, Equatable {
    let groupKey: String
    let route: MovieCacheRecoveryRoute
    let tokenUpdates: [MovieCacheRecoveryTokenUpdate]
}

enum MovieCacheRecoveryRoute: Codable, Equatable {
    case legacy(groupId: String?)
    case zone(groupId: String, scope: GroupScope, zoneName: String, ownerName: String)
}

@MainActor
protocol MovieCacheRecoveryLoading {
    func fetchFullSnapshot(forGroupId groupId: String?) async throws -> MovieCacheRecoverySnapshot
    func validateRecoverySnapshot(_ snapshot: MovieCacheRecoverySnapshot, forGroupId groupId: String?) throws
    func commitRecoverySnapshot(_ snapshot: MovieCacheRecoverySnapshot, forGroupId groupId: String?) throws
}

extension MovieCacheRecoveryLoading {
    func validateRecoverySnapshot(_ snapshot: MovieCacheRecoverySnapshot, forGroupId groupId: String?) throws {}
    func commitRecoverySnapshot(_ snapshot: MovieCacheRecoverySnapshot, forGroupId groupId: String?) throws {}
}

nonisolated enum MovieCacheRecoveryError: LocalizedError, Sendable {
    case ratingsUnavailable
    case routeChanged
    case checkpointChanged
    case missingCheckpoint
    case invalidRecord

    var errorDescription: String? {
        switch self {
        case .ratingsUnavailable:
            return "Die Bewertungen konnten nicht vollständig abgerufen werden."
        case .routeChanged:
            return "Der Gruppenkontext hat sich geändert. Bitte den Abruf erneut starten."
        case .checkpointChanged:
            return "Der Synchronisierungsstand hat sich geändert. Bitte den Abruf erneut starten."
        case .missingCheckpoint:
            return "CloudKit hat keinen vollständigen Abrufstand geliefert."
        case .invalidRecord:
            return "Der Cloud-Bestand enthält einen unvollständigen oder widersprüchlichen Datensatz."
        }
    }
}
