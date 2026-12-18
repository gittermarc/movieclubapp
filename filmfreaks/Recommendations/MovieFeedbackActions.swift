import Combine
import Foundation

/// One instance per presenting host. The owner of the file never owns a
/// window's retry callback or hands an undo receipt to a second window.
@MainActor
final class MovieFeedbackActions: ObservableObject {
    /// Outlives the card, but never a change of perspective or detail target.
    nonisolated enum Origin: Equatable, Sendable {
        case discovery(MovieSearchActionContext, generation: UUID)
        case detail(Int?, activation: UUID, request: UUID, source: MovieMetadataRecommendationSource?)
    }

    nonisolated struct Receipt: Equatable, Sendable {
        let context: MovieFeedbackContext
        let entry: MovieFeedbackEntry
        let origin: Origin?
    }

    struct Failure {
        let id = UUID()
        let context: MovieFeedbackContext
        let error: MovieFeedbackError
        let origin: Origin?
        let retry: @MainActor () -> Void
    }

    @Published private(set) var receipt: Receipt?
    @Published private(set) var failure: Failure?
    @Published private(set) var busy = false
    private var request: UUID?

    func hide(_ result: TMDbMovieResult, in store: MovieFeedbackStore,
              visibility: MovieFeedbackVisibility, origin: Origin? = nil,
              isCurrent: @escaping @MainActor () -> Bool) {
        guard !busy, result.id > 0, let context = visibility.context, visibility.canHide,
              !visibility.hiddenIDs.contains(result.id),
              store.visibility(for: context.writeContext) == visibility, isCurrent() else { return }
        let token = begin()
        let year = MovieMetadataMembershipResolver.year(from: result.release_date).flatMap { Int($0) }
        Task { @MainActor [weak self] in
            let entry = await store.hide(movieID: result.id, title: result.title, year: year,
                                         context: context) { [weak self, weak store] in
                self?.request == token && store?.visibility(for: context.writeContext) == visibility && isCurrent()
            }
            guard let self, self.finish(token), store.context == context else { return }
            if let entry, store.entries.contains(entry) {
                self.receipt = Receipt(context: context, entry: entry, origin: origin)
            } else if let error = store.state.error, isCurrent() {
                self.failure = Failure(context: context, error: error, origin: origin) { [weak self, weak store] in
                    guard let store else { return }
                    self?.hide(result, in: store, visibility: visibility, origin: origin, isCurrent: isCurrent)
                }
            }
        }
    }

    func undo(_ original: Receipt, in store: MovieFeedbackStore,
              isCurrent: @escaping @MainActor () -> Bool) {
        guard !busy, receipt == original, store.context == original.context,
              store.entries.contains(original.entry), isCurrent() else { return }
        let token = begin()
        Task { @MainActor [weak self] in
            let removed = await store.undo(original.entry, context: original.context) { [weak self, weak store] in
                self?.request == token && store?.entries.contains(original.entry) == true && isCurrent()
            }
            guard let self, self.finish(token), store.context == original.context else { return }
            if removed || !store.entries.contains(original.entry) {
                self.receipt = nil
            } else if let error = store.state.error, isCurrent() {
                self.failure = Failure(context: original.context, error: error,
                                       origin: original.origin) { [weak self, weak store] in
                    guard let store else { return }
                    self?.undo(original, in: store, isCurrent: isCurrent)
                }
            }
        }
    }

    func retry(_ original: Failure, in store: MovieFeedbackStore) {
        guard !busy, failure?.id == original.id, store.context == original.context else { return }
        failure = nil
        original.retry()
    }

    func reconcile(with store: MovieFeedbackStore) {
        if let receipt, receipt.context != store.context || !store.entries.contains(receipt.entry) {
            self.receipt = nil
        }
        if let failure, failure.context != store.context || store.state.error == nil {
            self.failure = nil
        }
    }

    func discardRetry() { failure = nil }

    private func begin() -> UUID {
        let token = UUID()
        request = token
        busy = true
        failure = nil
        return token
    }

    private func finish(_ token: UUID) -> Bool {
        guard request == token else { return false }
        request = nil
        busy = false
        return true
    }
}
