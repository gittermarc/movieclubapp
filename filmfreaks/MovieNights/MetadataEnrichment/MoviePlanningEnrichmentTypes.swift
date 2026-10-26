import Foundation

nonisolated struct MoviePlanningMetadataNeeds: Equatable, Sendable {
    let facts: Bool
    let providerRegionCode: String?
    let needsGenres: Bool
    let needsRuntime: Bool

    init(facts: Bool = true, providerRegionCode: String? = nil,
         needsGenres: Bool = true, needsRuntime: Bool = true) {
        self.facts = facts
        self.needsGenres = needsGenres
        self.needsRuntime = needsRuntime
        self.providerRegionCode = providerRegionCode.flatMap {
            WatchProvidersRegionSettings.normalizedRegionCode($0)
                ?? $0.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        }
    }
}

nonisolated struct MoviePlanningMovieResult: Sendable {
    let facts: MovieSelectionCachedDetails?
    let providers: MoviePlanningProvidersResult?
    let failures: [MoviePlanningEnrichmentFailure]
}

nonisolated struct MoviePlanningBatchProgress: Sendable {
    let total: Int
    let completed: Int
    let results: [Int: MoviePlanningMovieResult]
}

nonisolated struct MoviePlanningBatchResult: Sendable {
    let movieIDs: [Int]
    let results: [Int: MoviePlanningMovieResult]
    let cancelled: Bool
}

nonisolated struct MoviePlanningEnrichmentFailure: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case cancelled, offline, missingAPIKey, rateLimited, invalidResponse, unavailable, cacheFailure, retryLimitReached
    }

    let kind: Kind
    let retryAfter: Date?

    var message: String {
        switch kind {
        case .cancelled: return "Prüfung abgebrochen; noch fehlende Daten bleiben ungeprüft."
        case .offline: return "Keine Verbindung. Bereits geprüfte Daten bleiben verwendbar."
        case .missingAPIKey: return "TMDb-Zugang fehlt. Die Daten konnten nicht geprüft werden."
        case .rateLimited: return "TMDb begrenzt die Anfragen. Bitte den angegebenen Zeitpunkt abwarten."
        case .invalidResponse: return "TMDb hat keine verwendbare Antwort geliefert."
        case .unavailable: return "Die Datenprüfung ist momentan nicht verfügbar."
        case .cacheFailure: return "Die geprüften Daten konnten nicht sicher zwischengespeichert werden."
        case .retryLimitReached: return "Der zusätzliche Prüfversuch für diesen Batch ist bereits ausgeschöpft."
        }
    }

    func canRetry(at date: Date) -> Bool {
        guard kind != .cancelled, kind != .missingAPIKey, kind != .retryLimitReached else { return false }
        return retryAfter.map { date >= $0 } ?? true
    }

    static func classify(_ error: Error, now: Date) -> Self {
        if error is CancellationError { return .init(kind: .cancelled, retryAfter: nil) }
        if let cache = error as? MoviePlanningCacheError {
            switch cache {
            case .unsupportedVersion, .invalidEntry, .readFailed, .writeNotVerified:
                return .init(kind: .cacheFailure, retryAfter: nil)
            case .unavailable, .invalidRegion:
                return .init(kind: .unavailable, retryAfter: nil)
            }
        }
        if let transport = error as? MoviePlanningTransportError {
            switch transport {
            case .rateLimited(let seconds):
                return .init(kind: .rateLimited, retryAfter: seconds.map { now.addingTimeInterval(max(0, $0)) })
            case .httpStatus(let status):
                return .init(kind: status == 401 || status == 403 ? .missingAPIKey : .unavailable, retryAfter: nil)
            case .invalidResponse:
                return .init(kind: .invalidResponse, retryAfter: nil)
            }
        }
        if let tmdb = error as? TMDbError {
            switch tmdb {
            case .missingAPIKey: return .init(kind: .missingAPIKey, retryAfter: nil)
            case .decodingFailed: return .init(kind: .invalidResponse, retryAfter: nil)
            case .invalidURL, .requestFailed: return .init(kind: .unavailable, retryAfter: nil)
            }
        }
        if let urlError = error as? URLError {
            return .init(kind: urlError.code == .cancelled ? .cancelled : .offline, retryAfter: nil)
        }
        return .init(kind: .unavailable, retryAfter: nil)
    }
}
