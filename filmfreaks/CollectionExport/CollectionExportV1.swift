import Foundation

/// Validate the projected values at either file boundary. Never choose rows,
/// repair input or look up a person here. PR02 owns all selection decisions.
nonisolated enum CollectionExportV1 {
    static func document(_ document: CollectionExportDocument) throws {
        guard document.schemaVersion == 1, !document.timeZone.isEmpty else {
            throw CollectionExportFileError.encodingFailed
        }
    }

    static func selection(_ selection: CollectionExportSelection) throws {
        // Reject inconsistent inputs instead of silently changing the selected scope.
        guard selection.ratings != .none || !(selection.reviewerNames || selection.comments || selection.backlogRatings),
              selection.movies != .watched || !selection.backlogRatings,
              selection.movies != .backlog || !selection.locations,
              selection.movies != .backlog || selection.ratings == .none || selection.backlogRatings else {
            throw CollectionExportFileError.encodingFailed
        }
    }

    static func film(_ film: CollectionExportFilm, selection: CollectionExportSelection) throws {
        let watched = film.list == .watched
        guard selection.movies == .both || selection.movies == (watched ? .watched : .backlog),
              (film.tmdbId ?? 1) > 0,
              (film.watchedDate == nil) == (film.watchedDay == nil),
              film.watchedLocation == nil || (watched && selection.locations),
              film.ratings.isEmpty || (selection.ratings != .none && (watched || selection.backlogRatings)) else {
            throw CollectionExportFileError.encodingFailed
        }
    }

    static func rating(_ rating: CollectionExportRating, selection: CollectionExportSelection) throws {
        guard rating.reviewerName == nil || selection.reviewerNames,
              rating.comment == nil || selection.comments,
              selection.ratings != .mine || rating.profileKey != nil else {
            throw CollectionExportFileError.encodingFailed
        }
    }

    static func date(_ value: String, dayOnly: Bool) throws {
        var input = value.utf8.makeIterator()
        let pattern = dayOnly ? "0000-00-00" : "0000-00-00T00:00:00.000Z"
        for expected in pattern.utf8 {
            guard let byte = input.next(),
                  expected == 48 ? (byte >= 48 && byte <= 57) : byte == expected else {
                throw CollectionExportFileError.encodingFailed
            }
        }
        guard input.next() == nil else { throw CollectionExportFileError.encodingFailed }
    }
}
