import Foundation

/// A row always acts on the activation and publication that produced it.
/// The store also checks the change ID against the file in its transaction.
@MainActor
struct SettingsHiddenRecommendations {
    let context: MovieFeedbackContext
    let state: MovieFeedbackState

    init?(_ store: MovieFeedbackStore) {
        guard let current = store.context else { return nil }
        context = current
        state = store.state
    }

    var canRestore: Bool {
        guard state.snapshot != nil else { return false }
        switch state.phase {
        case .ready, .failed(.unconfirmed), .failed(.unavailable): return true
        default: return false
        }
    }

    static func title(for entry: MovieFeedbackEntry) -> String {
        entry.title ?? "Film mit TMDb-ID \(entry.movieID)"
    }

    private func isCurrent(in store: MovieFeedbackStore) -> Bool {
        store.context == context && store.state.revision == state.revision
    }

    /// The shared store's last failed operation may belong to another window.
    func reload(in store: MovieFeedbackStore) async {
        guard state.error != nil, isCurrent(in: store) else { return }
        await store.load(context: context)
    }

    struct Retry {
        let context: MovieFeedbackContext
        let revision: UUID
        let changeID: UUID
    }

    func isRetry(_ retry: Retry?, for entry: MovieFeedbackEntry) -> Bool {
        retry?.context == context && retry?.revision == state.revision && retry?.changeID == entry.changeID
    }

    func restore(_ entry: MovieFeedbackEntry, in store: MovieFeedbackStore) async -> Retry? {
        guard canRestore, isCurrent(in: store),
              state.snapshot?.entries.contains(entry) == true else { return nil }
        var submitted = false
        let restored = await store.undo(entry, context: context) { [weak store, revision = state.revision] in
            // Repeat the publication check after any already queued work.
            guard store?.state.revision == revision else { return false }
            submitted = true
            return true
        }
        guard submitted, !restored, let current = Self(store), current.context == context,
              current.state.error != nil, current.canRestore,
              current.state.snapshot?.entries.contains(entry) == true else { return nil }
        return Retry(context: context, revision: current.state.revision, changeID: entry.changeID)
    }
}
