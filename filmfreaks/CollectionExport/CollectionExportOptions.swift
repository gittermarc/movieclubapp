import Foundation

nonisolated enum CollectionExportBacklogDecision: CaseIterable, Equatable, Sendable {
    case undecided, include, exclude
}

nonisolated enum CollectionExportProjectionError: Error, Equatable, Sendable {
    case backlogDecisionRequired
    case profileRequired
    case unrepresentableDate
}

/// Transient controls. Only a resolved selection can leave this boundary.
nonisolated struct CollectionExportOptions: Equatable, Sendable {
    private(set) var movies: CollectionExportMovies
    private(set) var ratings: CollectionExportRatings
    private(set) var backlogDecision: CollectionExportBacklogDecision
    private(set) var reviewerNames: Bool
    private(set) var comments: Bool
    private(set) var locations: Bool
    private(set) var reducedToFilmsOnly = false

    init(
        movies: CollectionExportMovies = .both, ratings: CollectionExportRatings = .none,
        backlogDecision: CollectionExportBacklogDecision = .undecided,
        reviewerNames: Bool = false, comments: Bool = false, locations: Bool = false
    ) {
        self.movies = movies
        self.ratings = ratings
        self.backlogDecision = backlogDecision
        self.reviewerNames = reviewerNames
        self.comments = comments
        self.locations = locations
        normalize()
    }

    var needsBacklogDecision: Bool {
        movies != .watched && ratings != .none && backlogDecision == .undecided
    }

    var excludedBacklogRatings: Bool {
        reducedToFilmsOnly || backlogDecision == .exclude
    }

    mutating func setMovies(_ value: CollectionExportMovies) {
        guard movies != value else { return }
        movies = value
        backlogDecision = .undecided
        reducedToFilmsOnly = false
        normalize()
    }

    mutating func setRatings(_ value: CollectionExportRatings) {
        guard ratings != value else { return }
        ratings = value
        // Previously released names and comments must not silently reach a new audience.
        reviewerNames = false
        comments = false
        backlogDecision = .undecided
        reducedToFilmsOnly = false
        normalize()
    }

    mutating func decideBacklog(_ value: CollectionExportBacklogDecision) {
        guard movies != .watched, ratings != .none else { return }
        backlogDecision = value
        normalize()
    }

    mutating func setReviewerNames(_ enabled: Bool) { reviewerNames = enabled && ratings != .none }
    mutating func setComments(_ enabled: Bool) { comments = enabled && ratings != .none }
    mutating func setLocations(_ enabled: Bool) { locations = enabled && movies != .backlog }

    func resolved() throws -> CollectionExportSelection {
        guard !needsBacklogDecision else { throw CollectionExportProjectionError.backlogDecisionRequired }
        return CollectionExportSelection(
            movies: movies, ratings: ratings, backlogRatings: backlogDecision == .include,
            reviewerNames: reviewerNames, comments: comments, locations: locations
        )
    }

    private mutating func normalize() {
        if movies == .backlog {
            locations = false
            if ratings != .none, backlogDecision == .exclude {
                ratings = .none
                reducedToFilmsOnly = true
            }
        }
        if ratings == .none {
            reviewerNames = false
            comments = false
        }
        if movies == .watched || ratings == .none { backlogDecision = .undecided }
    }
}
