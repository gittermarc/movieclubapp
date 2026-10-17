import Foundation

nonisolated enum ContentPersonalRatingFilter: String, CaseIterable, Identifiable, Sendable {
    case all
    case missingOwnRating

    var id: String { rawValue }
}

nonisolated enum ContentOwnRatingStatus: Equatable, Sendable {
    case submitted
    case missing
    case ambiguous
    case unavailable
}

/// A value snapshot of the same identity and activation contract as the editor.
/// Baseline IDs may be supplied by an already known session; building lists
/// never opens draft files or interprets the rating sync journal.
nonisolated struct ContentPersonalRatingContext: Equatable, Sendable {
    let groupId: String?
    let userGroupId: String?
    let selectedUser: User?
    let members: [User]
    let writeContext: MovieRatingWriteContext
    let baselineRatingIDs: [UUID: UUID]

    init(
        groupId: String?, userGroupId: String?, selectedUser: User?, members: [User],
        writeContext: MovieRatingWriteContext, baselineRatingIDs: [UUID: UUID] = [:]
    ) {
        self.groupId = RatingDraftKey.canonicalGroupId(groupId)
        self.userGroupId = RatingDraftKey.canonicalGroupId(userGroupId)
        self.selectedUser = selectedUser
        self.members = members
        self.writeContext = writeContext
        self.baselineRatingIDs = baselineRatingIDs
    }

    static let unavailable = ContentPersonalRatingContext(
        groupId: nil, userGroupId: nil, selectedUser: nil, members: [],
        writeContext: MovieRatingWriteContext(groupId: nil, activationID: UUID())
    )

    var isAvailable: Bool {
        // The movie ID does not affect context validity. This stable value
        // avoids maintaining a second definition of the editor's contract.
        editorContext(movieId: writeContext.activationID) != nil
    }

    func status(in movie: Movie) -> ContentOwnRatingStatus {
        guard let context = editorContext(movieId: movie.id) else { return .unavailable }
        switch OwnMovieRatingResolver.resolution(
            in: movie.ratings, reviewerId: context.key.reviewerId,
            reviewerName: context.reviewerName, members: members,
            baselineRatingID: baselineRatingIDs[movie.id]
        ) {
        case .rating: return .submitted
        case .missing: return .missing
        case .ambiguous: return .ambiguous
        case .unavailable: return .unavailable
        }
    }

    private func editorContext(movieId: UUID) -> RatingDraftEditorContext? {
        RatingDraftContextResolver.context(
            groupId: groupId, userGroupId: userGroupId, selectedUser: selectedUser,
            members: members, movieId: movieId, writeContext: writeContext
        )
    }
}
