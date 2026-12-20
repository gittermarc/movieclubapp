import Foundation

nonisolated extension CollectionExportBytes {
    mutating func jsonFilm(_ film: CollectionExportFilm, selection: CollectionExportSelection) throws {
        let watched = film.list == .watched
        guard selection.movies == .both || selection.movies == (watched ? .watched : .backlog),
              (film.tmdbId ?? 1) > 0,
              (film.watchedDate == nil) == (film.watchedDay == nil),
              film.watchedLocation == nil || (watched && selection.locations),
              film.ratings.isEmpty || (selection.ratings != .none && (watched || selection.backlogRatings)) else {
            throw CollectionExportFileError.encodingFailed
        }
        try writeASCII("{\"filmKey\":")
        try jsonText(film.filmKey)
        try writeASCII(",\"list\":")
        try jsonText(film.list.rawValue)
        try writeASCII(",\"title\":")
        try jsonText(film.title)
        try writeASCII(",\"year\":")
        try jsonText(film.year)
        try writeASCII(",\"tmdbId\":")
        try jsonNumber(film.tmdbId)
        try writeASCII(",\"watchedDate\":")
        try jsonDate(film.watchedDate)
        try writeASCII(",\"watchedDay\":")
        try jsonDate(film.watchedDay, dayOnly: true)
        try writeASCII(",\"watchedLocation\":")
        try jsonText(film.watchedLocation)
        try writeASCII(",\"addedAt\":")
        try jsonDate(film.addedAt)
        try writeASCII(",\"genres\":")
        try jsonStrings(film.genres)
        try writeASCII(",\"directors\":")
        try jsonStrings(film.directors)
        try writeASCII(",\"cast\":")
        try jsonStrings(film.cast)
        try writeASCII(",\"ratings\":[")
        for (index, rating) in film.ratings.enumerated() {
            try Self.checkCancellation()
            if index != 0 { try writeASCII(",") }
            try jsonRating(rating, selection: selection)
        }
        try writeASCII("]}")
    }

    private mutating func jsonRating(
        _ rating: CollectionExportRating, selection: CollectionExportSelection
    ) throws {
        guard rating.reviewerName == nil || selection.reviewerNames,
              rating.comment == nil || selection.comments,
              selection.ratings != .mine || rating.profileKey != nil else {
            throw CollectionExportFileError.encodingFailed
        }
        try writeASCII("{\"ratingKey\":")
        try jsonText(rating.ratingKey)
        try writeASCII(",\"profileKey\":")
        try jsonText(rating.profileKey)
        try writeASCII(",\"reviewerName\":")
        try jsonText(rating.reviewerName)
        try writeASCII(",\"updatedAt\":")
        try jsonDate(rating.updatedAt)
        try writeASCII(",\"fazitScore\":")
        try jsonNumber(rating.fazitScore)
        try writeASCII(",\"scores\":")
        try jsonScores(rating.scores)
        try writeASCII(",\"comment\":")
        try jsonText(rating.comment)
        try writeASCII("}")
    }

    private mutating func jsonScores(_ scores: CollectionExportScores) throws {
        try writeASCII("{\"action\":")
        try jsonNumber(scores.action)
        try writeASCII(",\"suspense\":")
        try jsonNumber(scores.suspense)
        try writeASCII(",\"emotion\":")
        try jsonNumber(scores.emotion)
        try writeASCII(",\"humor\":")
        try jsonNumber(scores.humor)
        try writeASCII(",\"music\":")
        try jsonNumber(scores.music)
        try writeASCII(",\"ambition\":")
        try jsonNumber(scores.ambition)
        try writeASCII(",\"erotic\":")
        try jsonNumber(scores.erotic)
        try writeASCII("}")
    }
}
