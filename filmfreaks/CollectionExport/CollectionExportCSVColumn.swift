import Foundation

/// One fixed order for both the header and every record. No per-row array.
nonisolated enum CollectionExportCSVColumn: String, CaseIterable, Sendable {
    case schemaVersion, exportedAt, timeZone, movies, ratings, backlogRatings, reviewerNames, comments, locations
    case rowType, filmKey, list, title, year, tmdbId, watchedDate, watchedDay, watchedLocation, addedAt
    case genres, directors, cast, ratingKey, profileKey, reviewerName, updatedAt, fazitScore
    case action, suspense, emotion, humor, music, ambition, erotic, comment

    static let order = CollectionExportCSVColumn.allCases

    func write(
        to output: inout CollectionExportBytes, document: CollectionExportDocument,
        film: CollectionExportFilm, rating: CollectionExportRating?
    ) throws {
        let selection = document.selection
        switch self {
        case .schemaVersion: try output.csvNumber(document.schemaVersion)
        case .exportedAt: try output.writeASCII(document.exportedAt)
        case .timeZone: try output.csvText(document.timeZone)
        case .movies: try output.writeASCII(selection.movies.rawValue)
        case .ratings: try output.writeASCII(selection.ratings.rawValue)
        case .backlogRatings: try output.csvBoolean(selection.backlogRatings)
        case .reviewerNames: try output.csvBoolean(selection.reviewerNames)
        case .comments: try output.csvBoolean(selection.comments)
        case .locations: try output.csvBoolean(selection.locations)
        case .rowType: try output.writeASCII(rating == nil ? "movie" : "rating")
        case .filmKey: try output.csvText(film.filmKey)
        case .list: try output.writeASCII(film.list.rawValue)
        case .title: try output.csvText(film.title)
        case .year: try output.csvText(film.year)
        case .tmdbId: try output.csvNumber(film.tmdbId)
        case .watchedDate: try output.csvDate(film.watchedDate)
        case .watchedDay: try output.csvDate(film.watchedDay, dayOnly: true)
        case .watchedLocation: try output.csvText(film.watchedLocation)
        case .addedAt: try output.csvDate(film.addedAt)
        case .genres: try output.csvNames(film.genres)
        case .directors: try output.csvNames(film.directors)
        case .cast: try output.csvNames(film.cast)
        case .ratingKey: try output.csvText(rating?.ratingKey)
        case .profileKey: try output.csvText(rating?.profileKey)
        case .reviewerName: try output.csvText(rating?.reviewerName)
        case .updatedAt: try output.csvDate(rating?.updatedAt)
        case .fazitScore: try output.csvNumber(rating?.fazitScore)
        case .action: try output.csvNumber(rating?.scores.action)
        case .suspense: try output.csvNumber(rating?.scores.suspense)
        case .emotion: try output.csvNumber(rating?.scores.emotion)
        case .humor: try output.csvNumber(rating?.scores.humor)
        case .music: try output.csvNumber(rating?.scores.music)
        case .ambition: try output.csvNumber(rating?.scores.ambition)
        case .erotic: try output.csvNumber(rating?.scores.erotic)
        case .comment: try output.csvText(rating?.comment)
        }
    }
}
