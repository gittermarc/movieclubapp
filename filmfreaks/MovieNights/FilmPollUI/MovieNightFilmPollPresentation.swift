import Foundation

/// Captured once before a handoff. A later store activation cannot renew it.
@MainActor
struct MovieNightFilmPollPresentation: Identifiable {
    let id = UUID()
    let context: MovieRatingWriteContext
    let eventID: UUID?
    let presetID: UUID?
    let pollID: UUID?
    let authority: MovieNightPlanningAuthority
    let identity: MovieNightPresentationIdentity

    init(movies: MovieStore, users: UserStore, nights: MovieNightStore,
         authority: MovieNightPlanningAuthority, eventID: UUID? = nil,
         presetID: UUID? = nil, pollID: UUID? = nil) {
        context = movies.ratingWriteContext
        self.eventID = eventID; self.presetID = presetID; self.pollID = pollID
        self.authority = authority
        identity = MovieNightPresentationIdentity(movies: movies, users: users, nights: nights)
    }

    var isCurrent: Bool { identity.isCurrent }
}
