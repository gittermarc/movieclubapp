import Foundation

/// Window-owned presentation only. No cache payload, transport or domain state.
nonisolated struct MovieDiscoveryShelfState: Identifiable, Equatable, Sendable {
    nonisolated enum Phase: String, Sendable { case idle, loading, refreshing, ready, empty, failed }

    let kind: MovieDiscoveryShelfKind
    let subtitle: String?
    var value: MovieDiscoveryShelfValue?
    var phase: Phase = .idle
    var errorMessage: String?
    var wasInterrupted = false
    var revalidationPending = false

    var id: String { kind.rawValue }
    var isBusy: Bool { phase == .loading || phase == .refreshing }
    var shelf: MovieDiscoveryShelf {
        value?.shelf ?? MovieDiscoveryShelf(kind: kind, subtitle: subtitle, results: [], errorMessage: errorMessage)
    }

    func needsAutomaticLoad(at date: Date) -> Bool {
        if wasInterrupted { return true }
        if phase == .failed || isBusy { return false }
        guard let value else { return true }
        return date > value.freshUntil
    }

    func visible(at date: Date) -> Self {
        var copy = self
        if let value, !value.isUsable(at: date) { copy.value = nil }
        return copy
    }

    mutating func begin(at date: Date, force: Bool) {
        if let value, !value.isUsable(at: date) { self.value = nil }
        phase = value == nil ? .loading : .refreshing
        errorMessage = nil
        wasInterrupted = false
        revalidationPending = force
    }

    mutating func apply(_ event: MovieDiscoveryShelfEvent, at date: Date) {
        guard event.kind == kind else { return }
        switch event {
        case .loading:
            phase = value == nil ? .loading : .refreshing
        case .cached(let incoming, let revalidating):
            guard incoming.isUsable(at: date) else { return }
            value = incoming
            phase = revalidating ? .refreshing : completedPhase
            errorMessage = nil
            revalidationPending = revalidating
        case .loaded(let incoming):
            value = incoming.isUsable(at: date) ? incoming : nil
            phase = completedPhase
            errorMessage = nil
            revalidationPending = false
        case .failed(_, let message, let fallback):
            if let fallback, fallback.isUsable(at: date) { value = fallback }
            if let value, !value.isUsable(at: date) { self.value = nil }
            phase = .failed
            errorMessage = message
            revalidationPending = false
        }
        wasInterrupted = false
    }

    mutating func interrupt() {
        guard isBusy else { return }
        phase = value == nil ? .idle : completedPhase
        wasInterrupted = true
    }

    private var completedPhase: Phase { value?.shelf.results.isEmpty == false ? .ready : .empty }
}
