import Foundation

nonisolated struct YearInReviewContribution: Equatable, Sendable {
    let value: Double?
    let source: MovieTasteScoreSource
    let ownership: MovieTasteOwnership

    init(_ contribution: MovieTasteContribution) {
        value = contribution.value
        source = contribution.source
        ownership = contribution.ownership
    }
}

/// One local movie. No reviewer names, raw ratings, artwork or location.
nonisolated struct YearInReviewFilm: Equatable, Sendable {
    let id: UUID
    let title: String
    let watchedDate: Date?
    let genreIDs: Set<Int>
    let directors: [Int: String]
    let cast: [Int: String]
    let contributions: [UUID: YearInReviewContribution]

    init(movie: Movie, reviewers: inout MovieTasteReviewerIndex) {
        id = movie.id
        title = movie.title
        watchedDate = movie.watchedDate
        let ids = Set((movie.genreIds ?? []).filter { $0 > 0 })
        // Names and IDs can be independently edited. Never zip the two arrays.
        genreIDs = ids.isEmpty
            ? Set((movie.genres ?? []).compactMap { MovieSelectionGenre.id(forExactName: $0) })
            : ids
        directors = Self.credits(movie.directors)
        cast = Self.credits(movie.cast)
        contributions = reviewers.resolve(movie.ratings).mapValues { YearInReviewContribution($0) }
    }

    /// Use the full local credits, without the recommendation ranking limit.
    private static func credits(_ rows: [CastMember]?) -> [Int: String] {
        var names: [Int: String] = [:]
        for person in rows ?? [] where person.personId > 0 {
            let name = person.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard names[person.personId] == nil,
                  name.rangeOfCharacter(from: .alphanumerics) != nil else { continue }
            switch name.lowercased() {
            case "unbekannt", "unknown", "keine angabe", "n/a": continue
            default: break
            }
            names[person.personId] = name
        }
        return names
    }
}
