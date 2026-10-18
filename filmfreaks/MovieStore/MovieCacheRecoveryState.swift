import Foundation

nonisolated struct MovieCacheRecoveryPreview: Equatable {
    let watchedCount: Int
    let backlogCount: Int
    let ratingCount: Int
    let pendingMovieCount: Int
    let pendingRatingCount: Int
}

nonisolated enum MovieCacheRecoveryState: Equatable {
    case idle
    case loading
    case ready(MovieCacheRecoveryPreview)
    case completed(backupDirectory: URL)
    case failed(String)
}

@MainActor
struct MovieCacheRecoverySession {
    let id: UUID
    let context: MovieRatingWriteContext
    let snapshot: MovieCacheRecoverySnapshot
    let initialMovieIntents: [MovieCloudDirtyJournalEntry]
    let initialRatingIntents: [RatingCloudMutation]
    let presenceRevision: UInt64
    let ratingRevision: UInt64
}

nonisolated enum MovieCacheRecoveryStoreError: LocalizedError {
    case unavailable
    case invalidSnapshot
    case contextChanged

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "Der vollständige iCloud-Abruf ist für diese Sammlung nicht verfügbar."
        case .invalidSnapshot:
            return "Die iCloud-Antwort ist unvollständig oder enthält widersprüchliche Filme. Die vorhandenen Daten bleiben erhalten."
        case .contextChanged:
            return "Die ausgewählte Gruppe hat sich geändert. Bitte starte den Abruf erneut."
        }
    }
}
