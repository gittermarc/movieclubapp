#if targetEnvironment(simulator)
import Foundation
@testable import filmfreaks

/// Independent UTF-8 reference for the complete synthetic document in the contract.
enum CollectionExportJSONExample {
    static let reference = [
        #"{"schemaVersion":1,"exportedAt":"2026-09-30T12:00:00.000Z","timeZone":"Europe/Berlin","#,
        #""selection":{"movies":"watched","ratings":"all","backlogRatings":false,"#,
        #""reviewerNames":false,"comments":true,"locations":false},"#,
        #""films":[{"filmKey":"F000001","list":"watched","title":"März 🎬","year":"1998/99","tmdbId":27,"#,
        #""watchedDate":"2025-12-31T23:15:00.125Z","watchedDay":"2026-01-01","watchedLocation":null,"#,
        #""addedAt":null,"genres":["Drama"],"directors":[],"cast":null,"#,
        #""ratings":[{"ratingKey":"R000001","profileKey":"P000001","reviewerName":null,"#,
        #""updatedAt":null,"fazitScore":8,"scores":{"action":0,"suspense":3,"emotion":null,"#,
        #""humor":null,"music":2,"ambition":null,"erotic":null},"comment":"=Echo\n\"Ja\" \\ 🎬"}]}]}"#
    ].joined()

    static func document(
        version: Int = 1, exportedAt: String = "2026-09-30T12:00:00.000Z",
        comment: String = "=Echo\n\"Ja\" \\ 🎬", allowComment: Bool = true
    ) -> CollectionExportDocument {
        let selection = CollectionExportSelection(
            movies: .watched, ratings: .all, backlogRatings: false,
            reviewerNames: false, comments: allowComment, locations: false
        )
        let scores = CollectionExportScores(
            action: 0, suspense: 3, emotion: nil, humor: nil, music: 2, ambition: nil, erotic: nil
        )
        let rating = CollectionExportRating(
            ratingKey: "R000001", profileKey: "P000001", reviewerName: nil, updatedAt: nil,
            fazitScore: 8, scores: scores, comment: comment
        )
        let film = CollectionExportFilm(
            filmKey: "F000001", list: .watched, title: "März 🎬", year: "1998/99", tmdbId: 27,
            watchedDate: "2025-12-31T23:15:00.125Z", watchedDay: "2026-01-01",
            watchedLocation: nil, addedAt: nil, genres: ["Drama"], directors: [], cast: nil, ratings: [rating]
        )
        return CollectionExportDocument(
            schemaVersion: version, exportedAt: exportedAt, timeZone: "Europe/Berlin",
            selection: selection, films: [film]
        )
    }
}
#endif
