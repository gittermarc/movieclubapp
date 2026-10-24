import Foundation

/// Transient editor values. An unchanged optional field preserves its original
/// bytes; clearing it is an explicit patch, never an empty replacement snapshot.
nonisolated struct MovieNightEditDraft: Equatable, Sendable {
    var start: Date
    var note: String
    var removesNote = false
    var movie: MovieNightOptionalChange<MovieNightMovieRef> = .unchanged

    init(event: MovieNightEvent) {
        start = event.proposedStart
        note = event.note ?? ""
    }

    func change(from baseline: MovieNightEvent, operationID: UUID, at date: Date) throws -> MovieNightEventChange {
        let moved = try MovieNightTermIdentity.milliseconds(start)
            != MovieNightTermIdentity.milliseconds(baseline.proposedStart)
        let notePatch: MovieNightOptionalChange<String>
        if removesNote { notePatch = baseline.note == nil ? .unchanged : .remove }
        else if note == (baseline.note ?? "") { notePatch = .unchanged }
        else {
            let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed == baseline.note { notePatch = .unchanged }
            else { notePatch = trimmed.isEmpty ? .remove : .set(trimmed) }
        }
        let moviePatch: MovieNightOptionalChange<MovieNightMovieRef>
        if movie.applying(to: baseline.suggestedMovie) == baseline.suggestedMovie { moviePatch = .unchanged }
        else { moviePatch = movie }
        return MovieNightEventChange(operationID: operationID, baseline: baseline,
            proposedStart: moved ? start : nil, note: notePatch, suggestedMovie: moviePatch, requestedAt: date)
    }

    /// Called only by the explicit review action after the current store values
    /// have been shown. Unedited fields follow that reviewed baseline.
    func reviewing(_ latest: MovieNightEvent, previous: MovieNightEvent) throws -> Self {
        let intent = try change(from: previous, operationID: UUID(), at: previous.updatedAt)
        var next = Self(event: latest)
        if let start = intent.proposedStart { next.start = start }
        if intent.note != .unchanged {
            next.note = intent.note.applying(to: latest.note) ?? ""
            next.removesNote = intent.note == .remove
        }
        next.movie = intent.suggestedMovie
        return next
    }
}
