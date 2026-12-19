import Foundation

/// Home supplies its original projection context. The shell resolves the current
/// identities only after the shared draft checkpoint and presentation handoff.
nonisolated struct ClubHomeActionRequest: Equatable, Sendable {
    let context: ClubHomeContext
    let action: ClubHomeAction
}

nonisolated enum ClubHomeAction: Equatable, Sendable {
    case movieNight(eventID: UUID)
    case allResponses
    case missingRatings
    case startRatingRun
    case ownRating(movieID: UUID)
    case resumeRating(ClubRatingDraftSelection)
    case ratingDrafts
    case activity
    case goals
    case yearInReview
    case tasteDynamics
    case calendar
    case roulette
    case polls
    case discover
}
