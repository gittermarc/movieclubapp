internal import SwiftUI

extension MovieDetailPersonalInfoEditor {
    func beginDateSelection(for target: MovieDetailEditTarget?, today: Date = Date()) {
        guard let target, !target.isBacklog, let movie = currentMovie(for: target) else { return }
        dateError = nil
        dateSelection = MovieWatchedDateSelection(
            id: UUID(), target: target, originalDate: movie.watchedDate,
            proposedDate: movie.watchedDate ?? today
        )
    }

    func isCurrent(_ selection: MovieWatchedDateSelection) -> Bool {
        guard dateSelection?.id == selection.id,
              let movie = currentMovie(for: selection.target) else { return false }
        return movie.watchedDate == selection.originalDate
    }

    func cancelDateSelection(_ id: UUID) {
        guard dateSelection?.id == id else { return }
        dateSelection = nil
        dateError = nil
    }

    func confirmDateSelection(_ selection: MovieWatchedDateSelection, date: Date) {
        guard isCurrent(selection) else { return }
        if update(selection.target, mutation: { $0.watchedDate = date }) {
            cancelDateSelection(selection.id)
        } else {
            dateError = "Das Datum konnte nicht gespeichert werden. Bitte versuche es erneut."
        }
    }

    func removeDate(for target: MovieDetailEditTarget?, expectedDate: Date) {
        guard target?.isBacklog == false,
              currentMovie(for: target)?.watchedDate == expectedDate else { return }
        update(target) { $0.watchedDate = nil }
    }

    /// An old interactive dismissal cannot dismiss a newer selection.
    var dateSelectionPresentation: Binding<MovieWatchedDateSelection?> {
        let presentedID = dateSelection?.id
        return Binding(
            get: { self.dateSelection },
            set: { value in
                if value == nil, let presentedID { self.cancelDateSelection(presentedID) }
            }
        )
    }
}
