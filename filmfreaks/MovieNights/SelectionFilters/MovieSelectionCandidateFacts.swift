import Foundation

nonisolated struct MovieSelectionFactSeed: Equatable, Sendable {
    let movieID: UUID
    let tmdbID: Int?
    let genreIDs: [Int]
    let genreNames: [String]

    init(movie: Movie) {
        movieID = movie.id
        tmdbID = movie.tmdbId.flatMap { $0 > 0 ? $0 : nil }
        genreIDs = movie.genreIds ?? []
        genreNames = movie.genres ?? []
    }
}

/// Small immutable local projection. It deliberately carries no Movie model,
/// reviews, provider catalog, plot or persistent filter preferences.
nonisolated struct MovieSelectionCandidateFacts: Equatable, Sendable {
    let movieID: UUID
    let tmdbID: Int?
    let genreIDs: Set<Int>
    let genresComplete: Bool
    let genresFromCache: Bool
    let genreSourceDescription: String
    let runtimeMinutes: Int?
    let cacheStatus: MovieSelectionCacheStatus
    let cachedAt: Date?

    init(movie: Movie, cached: MovieSelectionCachedDetails? = nil) {
        self.init(seed: MovieSelectionFactSeed(movie: movie), cached: cached)
    }

    init(seed: MovieSelectionFactSeed, cached: MovieSelectionCachedDetails? = nil) {
        movieID = seed.movieID
        tmdbID = seed.tmdbID
        let ids = Set(seed.genreIDs.filter { $0 > 0 })
        let names = seed.genreNames
        let mapped = names.compactMap(MovieSelectionGenre.id(forExactName:))
        let localNamesComplete = !names.isEmpty && mapped.count == names.count
        let usable = cached?.status.isUsable == true
        if !ids.isEmpty {
            genreIDs = ids
            genresComplete = true
            genresFromCache = false
            genreSourceDescription = "Genre-IDs aus dem lokalen Film; Erfassungsalter nicht hinterlegt."
        } else if localNamesComplete {
            genreIDs = Set(mapped)
            genresComplete = true
            genresFromCache = false
            genreSourceDescription = "Exakt zugeordnete lokale Genrenamen; Erfassungsalter nicht hinterlegt."
        } else if usable, let cached, !cached.genreIDs.isEmpty {
            genreIDs = Set(mapped).union(cached.genreIDs)
            genresComplete = true
            genresFromCache = true
            genreSourceDescription = "Genres aus dem lokalen Metadatencache."
        } else {
            genreIDs = Set(mapped)
            genresComplete = false
            genresFromCache = false
            genreSourceDescription = "Lokale Genreangaben sind unvollständig."
        }
        runtimeMinutes = usable ? cached?.runtimeMinutes.flatMap { $0 > 0 ? $0 : nil } : nil
        cacheStatus = cached?.status ?? (tmdbID == nil ? .noTMDbID : .notRead)
        cachedAt = cached?.cachedAt
    }
}

nonisolated enum MovieSelectionCacheStatus: Equatable, Sendable {
    case notRead, noTMDbID, missing, unavailable, failed, expired, fresh, stale
    var isUsable: Bool { self == .fresh || self == .stale }

    var explanation: String {
        switch self {
        case .notRead: return "Lokaler Metadatencache noch nicht ausgewertet."
        case .noTMDbID: return "Keine TMDb-ID vorhanden; weitere Daten sind lokal nicht prüfbar."
        case .missing: return "Kein lokaler Metadatencache vorhanden."
        case .unavailable: return "Lokaler Metadatencache ist nicht verfügbar."
        case .failed: return "Lokaler Metadatencache konnte nicht gelesen werden."
        case .expired: return "Der lokale Metadatenstand ist zu alt und wird nicht als Nachweis verwendet."
        case .fresh: return "Frischer gespeicherter Metadatenstand."
        case .stale: return "Älterer, noch brauchbarer Metadatenstand; keine aktuelle Netzprüfung. Ausdrücklich erneut prüfbar."
        }
    }
}

nonisolated struct MovieSelectionCachedDetails: Equatable, Sendable {
    let genreIDs: Set<Int>
    let runtimeMinutes: Int?
    let status: MovieSelectionCacheStatus
    let cachedAt: Date?

    init(genreIDs: Set<Int> = [], runtimeMinutes: Int? = nil,
         status: MovieSelectionCacheStatus, cachedAt: Date? = nil) {
        self.genreIDs = genreIDs
        self.runtimeMinutes = runtimeMinutes
        self.status = status
        self.cachedAt = cachedAt
    }
}
