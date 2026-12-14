import Foundation

nonisolated enum MovieTasteRole: Int, CaseIterable, Sendable {
    case genre, director, cast, keyword
}

/// The role is part of the key. A person acting and directing is distinguishable.
nonisolated enum MovieTasteFeature: Hashable, Sendable {
    case genre(Int)
    case director(Int)
    case cast(Int)
    case keyword(Int)

    var role: MovieTasteRole {
        switch self {
        case .genre: return .genre
        case .director: return .director
        case .cast: return .cast
        case .keyword: return .keyword
        }
    }

    var id: Int {
        switch self {
        case .genre(let id), .director(let id), .cast(let id), .keyword(let id): return id
        }
    }

    static func extract(from movie: Movie) -> Set<MovieTasteFeature> {
        var result = Set<MovieTasteFeature>()
        for id in movie.genreIds ?? [] where id > 0 { result.insert(.genre(id)) }
        if result.isEmpty {
            for name in movie.genres ?? [] {
                if let id = MovieSelectionGenre.id(forExactName: name) { result.insert(.genre(id)) }
            }
        }
        for id in movie.keywordIds ?? [] where id > 0 { result.insert(.keyword(id)) }
        for person in movie.directors ?? [] where person.personId > 0 {
            result.insert(.director(person.personId))
        }
        var count = 0
        for person in movie.cast ?? [] where person.personId > 0 {
            if result.insert(.cast(person.personId)).inserted { count += 1 }
            if count == MovieTasteHeuristic.castLimit { break }
        }
        return result
    }
}
