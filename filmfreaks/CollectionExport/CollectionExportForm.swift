/// Explicit edits only. No user identity, list contents or estimates in the form.
nonisolated enum CollectionExportChoice: Sendable {
    case movies(CollectionExportMovies)
    case ratings(CollectionExportRatings)
    case full
    case backlog(CollectionExportBacklogDecision)
    case names, comments, locations
    case format(CollectionExportFormat)
}

nonisolated struct CollectionExportForm: Sendable {
    var options: CollectionExportOptions
    var format: CollectionExportFormat
    let canChooseMine: Bool

    var showsBacklogChoice: Bool { options.movies != .watched && options.ratings != .none }
    var canPrepare: Bool {
        !options.needsBacklogDecision && (options.ratings != .mine || canChooseMine)
    }

    mutating func apply(_ action: CollectionExportChoice) {
        switch action {
        case .movies(let value): options.setMovies(value)
        case .ratings(let value):
            guard value != .mine || canChooseMine else { return }
            options.setRatings(value)
        case .full:
            options.setRatings(.all)
            options.setReviewerNames(true)
            options.setComments(true)
        case .backlog(let decision): options.decideBacklog(decision)
        case .names: options.setReviewerNames(!options.reviewerNames)
        case .comments: options.setComments(!options.comments)
        case .locations: options.setLocations(!options.locations)
        case .format(let value): format = value
        }
    }
}
