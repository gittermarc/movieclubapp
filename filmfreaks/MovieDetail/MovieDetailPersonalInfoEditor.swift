internal import SwiftUI
import Combine

/// Presentation state only; the existing MovieStore remains the sole owner.
@MainActor
final class MovieDetailPersonalInfoEditor: ObservableObject {
    @Published private(set) var target: MovieDetailEditTarget?
    @Published var dateSelection: MovieWatchedDateSelection?
    @Published var dateError: String?

    private var originalContext: MovieRatingWriteContext?
    private weak var store: MovieStore?
    private var movieBinding: Binding<Movie>?

    func appear(movie: Binding<Movie>, isBacklog: Bool, store: MovieStore) {
        if originalContext == nil { originalContext = store.ratingWriteContext }
        guard originalContext == store.ratingWriteContext else {
            invalidate()
            return
        }
        self.store = store
        movieBinding = movie
        if target?.movieID != movie.wrappedValue.id || target?.isBacklog != isBacklog {
            dateSelection = nil
            dateError = nil
            target = MovieDetailEditTarget(
                revisionID: UUID(), movieID: movie.wrappedValue.id,
                isBacklog: isBacklog, context: store.ratingWriteContext
            )
        }
    }

    func invalidate() {
        dateSelection = nil
        dateError = nil
        target = nil
        movieBinding = nil
    }

    func currentMovie(for target: MovieDetailEditTarget?) -> Movie? {
        guard let target, self.target == target,
              originalContext == target.context,
              let store, store.ratingWriteContext == target.context,
              movieBinding?.wrappedValue.id == target.movieID else { return nil }
        let list = target.isBacklog ? store.backlogMovies : store.movies
        return list.first { $0.id == target.movieID }
    }

    func locationBinding(for target: MovieDetailEditTarget?) -> Binding<String> {
        Binding(
            get: { self.currentMovie(for: target)?.watchedLocation ?? "" },
            set: { value in
                guard target?.isBacklog == false else { return }
                self.update(target) { $0.watchedLocation = Self.optionalText(value) }
            }
        )
    }

    func suggestedByBinding(for target: MovieDetailEditTarget?) -> Binding<String> {
        Binding(
            get: { self.currentMovie(for: target)?.suggestedBy ?? "" },
            set: { value in self.update(target) { $0.suggestedBy = Self.optionalText(value) } }
        )
    }

    @discardableResult
    func update(_ target: MovieDetailEditTarget?, mutation: (inout Movie) -> Void) -> Bool {
        guard let target, var latest = currentMovie(for: target), let movieBinding else { return false }
        let original = latest
        mutation(&latest)
        guard latest.id == target.movieID else { return false }
        if latest != original { movieBinding.wrappedValue = latest }
        return currentMovie(for: target) == latest
    }

    /// Retains the existing explicit move policy, including today's default.
    @discardableResult
    func markAsWatched(for target: MovieDetailEditTarget?, today: Date = Date()) -> Bool {
        guard let target, target.isBacklog, var moved = currentMovie(for: target),
              let store,
              let index = store.backlogMovies.firstIndex(where: { $0.id == target.movieID }) else { return false }
        if moved.watchedDate == nil { moved.watchedDate = today }
        store.backlogMovies.remove(at: index)
        guard store.ratingWriteContext == target.context,
              !store.backlogMovies.contains(where: { $0.id == target.movieID }) else { return false }
        if !store.movies.contains(where: { $0.id == target.movieID }) { store.movies.append(moved) }
        return store.ratingWriteContext == target.context && store.movies.contains(where: { $0.id == target.movieID })
    }

    private static func optionalText(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
