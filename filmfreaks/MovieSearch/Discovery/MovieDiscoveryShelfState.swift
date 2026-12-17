import Foundation

/// Window-local presentation. Values retain the public response only for this input.
nonisolated struct MovieDiscoveryShelfState: Identifiable, Equatable, Sendable {
    nonisolated enum Phase: String, Sendable { case idle, loading, refreshing, ready, empty, partial, failed }

    let kind: MovieDiscoveryShelfKind
    let subtitle: String?
    var value: MovieDiscoveryShelfValue?
    var phase: Phase = .idle
    var errorMessage: String?
    var wasInterrupted = false
    var revalidationPending = false

    var id: String { kind.rawValue }
    var isBusy: Bool { phase == .loading || phase == .refreshing }
    var canRetry: Bool { phase == .failed || phase == .partial }
    var shelf: MovieDiscoveryShelf {
        value?.shelf.reporting(errorMessage)
            ?? MovieDiscoveryShelf(kind: kind, subtitle: subtitle, results: [], errorMessage: errorMessage)
    }

    func needsAutomaticLoad(at date: Date) -> Bool {
        if wasInterrupted { return true }
        if canRetry || isBusy { return false }
        guard let value else { return true }
        return date > value.freshUntil
    }

    func visible(at date: Date) -> Self {
        var copy = self
        copy.value = value?.at(date)
        if copy.value == nil {
            switch phase {
            case .partial:
                copy.phase = .failed
                copy.errorMessage = "Die Teilergebnisse sind abgelaufen. Bitte erneut versuchen."
            case .refreshing: copy.phase = .loading
            case .ready, .empty: copy.phase = .idle
            case .failed, .idle, .loading: break
            }
        }
        return copy
    }

    mutating func begin(at date: Date, force: Bool) {
        value = value?.at(date)
        phase = value == nil ? .loading : .refreshing
        errorMessage = nil
        wasInterrupted = false
        revalidationPending = force
    }

    mutating func apply(_ event: MovieDiscoveryShelfEvent, at date: Date) {
        guard event.kind == kind else { return }
        value = value?.at(date)
        switch event {
        case .loading:
            phase = value == nil ? .loading : .refreshing
        case .cached(let incoming, let revalidating):
            guard let cached = incoming.at(date) else {
                if !revalidating { finishWithError("Die gespeicherten Vorschläge sind abgelaufen.") }
                return
            }
            if revalidating {
                preferUsableContent(cached)
            } else {
                value = cached
            }
            phase = revalidating ? .refreshing : completedPhase
            errorMessage = nil
            revalidationPending = revalidating
        case .loaded(let incoming):
            guard let loaded = incoming.at(date) else {
                finishWithError("Die geladenen Vorschläge sind abgelaufen.")
                return
            }
            value = loaded
            phase = completedPhase
            errorMessage = nil
            revalidationPending = false
        case .partial(let incoming, let message):
            preferUsableContent(incoming.at(date))
            finishWithError(message)
        case .failed(_, let message, let fallback):
            preferUsableContent(fallback?.at(date))
            finishWithError(message)
        case .cancelled:
            interrupt()
            return
        }
        wasInterrupted = false
    }

    mutating func interrupt() {
        guard isBusy else { return }
        phase = value?.shelf.hasVisibleContent == true ? completedPhase : .idle
        wasInterrupted = true
    }

    /// During a retry the window may still hold usable cards even after cache eviction.
    /// Only a completed load can replace those cards with a confirmed empty result.
    private mutating func preferUsableContent(_ candidate: MovieDiscoveryShelfValue?) {
        guard let candidate, candidate.shelf.kind == kind else { return }
        if let current = value?.shelf, current.hasVisibleContent {
            guard candidate.shelf.hasVisibleContent else { return }
            if !current.isPartial && candidate.shelf.isPartial { return }
        }
        value = candidate
    }

    private mutating func finishWithError(_ message: String) {
        phase = value?.shelf.isPartial == true ? .partial : .failed
        errorMessage = message
        revalidationPending = false
    }

    private var completedPhase: Phase {
        if value?.shelf.isPartial == true { return .partial }
        return value?.shelf.hasVisibleContent == true ? .ready : .empty
    }
}
