import Foundation

/// One window's transport state and most recent projection. The reducer
/// never uses the already limited ranking as the source for the next run.
@MainActor
final class MovieSearchClubProjection {
    var row: MovieDiscoveryShelfState?
    var attempt = UUID()
    var displayed: MovieSearchClubResult?
    var pending: MovieSearchClubJob?
    var task: Task<Void, Never>?

    func cancelProjection() {
        task?.cancel()
        task = nil
        pending = nil
    }

    func interrupt() {
        cancelProjection()
        attempt = UUID()
        row?.interrupt()
    }

    func reset() {
        interrupt()
        row = nil
        displayed = nil
    }

    /// Keep a still-usable public pool and its deadlines for the plan comparison.
    /// Neither local explanations nor a seed title may survive the change.
    func discardPresentation() {
        cancelProjection()
        displayed = nil
        guard let value = row?.value else { return }
        guard let pool = value.unfilteredResponse else {
            row?.value = nil
            return
        }
        let shelf = value.shelf
        let neutral = MovieDiscoveryShelf(kind: shelf.kind, results: shelf.results,
            lastUpdated: shelf.lastUpdated, freshness: shelf.freshness, errorMessage: shelf.errorMessage,
            isPartial: shelf.isPartial, origins: shelf.origins)
        row?.value = MovieDiscoveryShelfValue(shelf: neutral, freshUntil: value.freshUntil,
            usableUntil: value.usableUntil, unfilteredResponse: pool)
    }
}

nonisolated struct MovieSearchClubJob: Sendable {
    let id = UUID()
    /// Stable only when the visible source is reprojected for local feedback.
    let publication: UUID
    let attempt: UUID
    let epoch: UUID
    let key: MovieSearchReadKey
    let neutral: MovieDiscoveryShelfValue
    let feedback: MovieFeedbackVisibility
}

nonisolated struct MovieSearchClubResult: Sendable {
    let job: MovieSearchClubJob
    let ranked: MovieDiscoveryShelfValue
    let evidence: MovieSearchClubEvidence
}

/// Compare resolved votes off the UI actor. updatedAt decides who won in
/// PR01. A later edit to the winning comment alone cannot change the rank.
nonisolated struct MovieSearchClubEvidence: Equatable, Sendable {
    private let plan: MovieDiscoverySeedPlan
    private let seeds: MovieRecommendationSeeds
    private let scope: MovieTasteScope?
    private let members: Set<UUID>
    private let films: [UUID: Film]

    nonisolated private struct Film: Equatable, Sendable {
        let watchedDate: Date?
        let features: Set<MovieTasteFeature>
        let votes: [UUID: Vote]
    }

    nonisolated private struct Vote: Equatable, Sendable {
        let id: UUID
        let value: Double
        let source: MovieTasteScoreSource
    }

    init(request: MovieDiscoveryRequest, input: MovieTasteInput?) {
        plan = request.seedPlan
        seeds = MovieRecommendationSeeds(request)
        scope = input?.scope
        members = input?.memberIDs ?? []
        films = input?.films.compactMapValues { film -> Film? in
            let votes = film.contributions.compactMapValues { row -> Vote? in
                guard let value = row.value else { return nil }
                return Vote(id: row.ratingID, value: value, source: row.source)
            }
            guard !votes.isEmpty else { return nil }
            return Film(watchedDate: film.watchedDate, features: film.features, votes: votes)
        } ?? [:]
    }
}
