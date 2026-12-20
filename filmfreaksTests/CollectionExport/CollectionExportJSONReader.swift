#if targetEnvironment(simulator)
import Foundation
@testable import filmfreaks

/// Independent wire contract. The PR02 value types are only used to compare the decoded results.
nonisolated enum CollectionExportJSONReader {
    private typealias Object = CollectionExportJSONReaderObject
    private typealias Failure = CollectionExportJSONReaderError

    static func read(_ data: Data) throws -> CollectionExportDocument {
        guard !data.starts(with: [0xEF, 0xBB, 0xBF]), !data.contains(0),
              String(data: data, encoding: .utf8) != nil else { throw Failure.invalidDocument }
        let raw = try CollectionExportJSONTestParser.read(data)
        let root = try Object(raw, keys: ["schemaVersion", "exportedAt", "timeZone", "selection", "films"])
        guard let version = try root.integer("schemaVersion"), version == 1,
              let instant = try root.date("exportedAt") else { throw Failure.invalidDocument }
        return try CollectionExportDocument(
            schemaVersion: version, exportedAt: instant, timeZone: root.value("timeZone", as: String.self),
            selection: selection(root.value("selection", as: [String: Any].self)),
            films: root.value("films", as: [Any].self).map(film)
        )
    }

    private static func selection(_ raw: Any) throws -> CollectionExportSelection {
        let object = try Object(raw, keys: [
            "movies", "ratings", "backlogRatings", "reviewerNames", "comments", "locations"
        ])
        let movies = try object.value("movies", as: String.self)
        let ratings = try object.value("ratings", as: String.self)
        guard ["both", "watched", "backlog"].contains(movies), let scope = CollectionExportMovies(rawValue: movies),
              ["none", "mine", "all"].contains(ratings), let mode = CollectionExportRatings(rawValue: ratings)
        else { throw Failure.invalidDocument }
        return try CollectionExportSelection(
            movies: scope, ratings: mode, backlogRatings: object.flag("backlogRatings"),
            reviewerNames: object.flag("reviewerNames"), comments: object.flag("comments"),
            locations: object.flag("locations")
        )
    }

    private static func film(_ raw: Any) throws -> CollectionExportFilm {
        let object = try Object(raw, keys: [
            "filmKey", "list", "title", "year", "tmdbId", "watchedDate", "watchedDay", "watchedLocation",
            "addedAt", "genres", "directors", "cast", "ratings"
        ])
        let name = try object.value("list", as: String.self)
        let id = try object.integer("tmdbId")
        guard ["watched", "backlog"].contains(name), let list = CollectionExportList(rawValue: name),
              (id ?? 1) > 0 else { throw Failure.invalidDocument }
        return try CollectionExportFilm(
            filmKey: object.value("filmKey", as: String.self), list: list, title: object.value("title", as: String.self),
            year: object.value("year", as: String.self), tmdbId: id,
            watchedDate: object.date("watchedDate"), watchedDay: object.date("watchedDay", dayOnly: true),
            watchedLocation: object.nullable("watchedLocation", as: String.self), addedAt: object.date("addedAt"),
            genres: object.nullable("genres", as: [String].self), directors: object.nullable("directors", as: [String].self),
            cast: object.nullable("cast", as: [String].self), ratings: object.value("ratings", as: [Any].self).map(rating)
        )
    }

    private static func rating(_ raw: Any) throws -> CollectionExportRating {
        let object = try Object(raw, keys: [
            "ratingKey", "profileKey", "reviewerName", "updatedAt", "fazitScore", "scores", "comment"
        ])
        let scores = try Object(object.value("scores", as: [String: Any].self), keys: [
            "action", "suspense", "emotion", "humor", "music", "ambition", "erotic"
        ])
        let values = try CollectionExportScores(
            action: scores.integer("action"), suspense: scores.integer("suspense"), emotion: scores.integer("emotion"),
            humor: scores.integer("humor"), music: scores.integer("music"), ambition: scores.integer("ambition"),
            erotic: scores.integer("erotic")
        )
        return try CollectionExportRating(
            ratingKey: object.value("ratingKey", as: String.self), profileKey: object.nullable("profileKey", as: String.self),
            reviewerName: object.nullable("reviewerName", as: String.self), updatedAt: object.date("updatedAt"),
            fazitScore: object.integer("fazitScore"), scores: values, comment: object.nullable("comment", as: String.self)
        )
    }
}
#endif
