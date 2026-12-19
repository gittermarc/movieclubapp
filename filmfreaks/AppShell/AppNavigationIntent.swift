import Foundation

/// The small cross-feature navigation API. Payloads contain identities, never Movie copies.
nonisolated enum AppNavigationIntent: Equatable, Sendable {
    case club(ClubHomeActionRequest)
    case calendar
    case roulette
    case polls
    case activity
    case pendingMovieNightResponses
    case ratingDrafts
    case movieNight(UUID)
    case discover(focusSearch: Bool)
    case moviesMissingOwnRatings
    case movie(UUID)
    case rating(MovieRatingFlowRequest)
    case statistics(AppStatisticsDestination)
    case settings
}

nonisolated enum AppClubDestination: Hashable, Sendable {
    case calendar
    case roulette
    case polls
    case activity
    case pendingMovieNightResponses
    case ratingDrafts
    case movieNight(AppMovieNightSelection)
}

nonisolated struct AppMovieNightSelection: Hashable, Sendable {
    let eventID: UUID
    let groupID: String?
    let activationID: UUID

    init(eventID: UUID, context: MovieRatingWriteContext) {
        self.eventID = eventID
        self.groupID = context.groupId
        self.activationID = context.activationID
    }

    var context: MovieRatingWriteContext {
        MovieRatingWriteContext(groupId: groupID, activationID: activationID)
    }

    func isCurrent(in context: MovieRatingWriteContext) -> Bool {
        self.context == context
    }
}

nonisolated enum AppStatisticsDestination: Hashable, Sendable {
    case overview
    case tasteDynamics
    case timeline
    case goals
    case yearInReview(UUID)
}

/// This selection also supplies the future split-view detail column on iPad.
nonisolated struct AppMovieSelection: Hashable, Sendable {
    let movieID: UUID
    let groupID: String?
    let activationID: UUID

    init(movieID: UUID, context: MovieRatingWriteContext) {
        self.movieID = movieID
        self.groupID = context.groupId
        self.activationID = context.activationID
    }

    var context: MovieRatingWriteContext {
        MovieRatingWriteContext(groupId: groupID, activationID: activationID)
    }

    func isCurrent(in context: MovieRatingWriteContext) -> Bool {
        self.context == context
    }
}

nonisolated enum AppShellPresentation: Identifiable, Equatable, Sendable {
    case users
    case groups
    case quickStart
    case rating(MovieRatingFlowRequest)

    var id: String {
        switch self {
        case .users: return "users"
        case .groups: return "groups"
        case .quickStart: return "quickStart"
        case .rating(let request): return "rating.\(request.id)"
        }
    }
}

nonisolated struct AppShellNavigationCommand: Identifiable, Equatable, Sendable {
    let id = UUID()
    let intent: AppNavigationIntent
    let context: MovieRatingWriteContext
}

nonisolated struct AppStatisticsScrollRequest: Identifiable, Equatable, Sendable {
    let id = UUID()
    let target: AppStatisticsDestination
    let context: MovieRatingWriteContext
}
