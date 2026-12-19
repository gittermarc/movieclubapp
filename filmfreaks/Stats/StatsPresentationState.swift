import Foundation

/// Presentation only. Expanding a section has no statistics or service dependency.
nonisolated struct StatsPresentationState {
    var expandedSections: Set<StatsPresentationSection> = []
    private(set) var pendingScrollRequest: AppStatisticsScrollRequest?
    private(set) var lastAppliedScrollRequestID: UUID?
    private(set) var tasteAnchorContext: MovieRatingWriteContext?

    @discardableResult
    mutating func receive(_ request: AppStatisticsScrollRequest, in context: MovieRatingWriteContext) -> Bool {
        guard request.context == context, request.id != lastAppliedScrollRequestID,
              request.target == .overview || request.target == .tasteDynamics else { return false }
        pendingScrollRequest = request
        if let section = StatsPresentationSection.required(for: request.target) {
            expandedSections.insert(section)
        }
        return true
    }

    func scrollTarget(for request: AppStatisticsScrollRequest, in context: MovieRatingWriteContext,
                      localSnapshotIsReady: Bool) -> AppStatisticsDestination? {
        guard pendingScrollRequest?.id == request.id, request.id != lastAppliedScrollRequestID,
              request.context == context else { return nil }
        switch request.target {
        case .overview:
            return .overview
        case .tasteDynamics:
            guard localSnapshotIsReady, expandedSections.contains(.taste),
                  tasteAnchorContext == context else { return nil }
            return .tasteDynamics
        case .timeline, .goals, .yearInReview:
            return nil
        }
    }

    mutating func didScroll(_ request: AppStatisticsScrollRequest, in context: MovieRatingWriteContext) {
        guard pendingScrollRequest?.id == request.id, request.context == context else { return }
        lastAppliedScrollRequestID = request.id
        pendingScrollRequest = nil
    }

    mutating func setTasteAnchorMounted(_ mounted: Bool, in context: MovieRatingWriteContext) {
        if mounted { tasteAnchorContext = context }
        else if tasteAnchorContext == context { tasteAnchorContext = nil }
    }

    mutating func contextDidChange(to context: MovieRatingWriteContext) {
        if pendingScrollRequest?.context != context { pendingScrollRequest = nil }
        if tasteAnchorContext != context { tasteAnchorContext = nil }
        // Section disclosure is a neutral view preference, like the retained period.
        // Scoped film/genre/person selections are invalidated by StatsView's lifecycle.
    }
}

nonisolated struct StatsPresentationScrollInput: Equatable {
    let request: AppStatisticsScrollRequest?
    let context: MovieRatingWriteContext
    let localSnapshotIsReady: Bool
    let tasteAnchorContext: MovieRatingWriteContext?
}
