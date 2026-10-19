import Foundation

extension ClubHomeModel {
    /// All shell browsing consumers reuse the window's existing personal epoch.
    /// No additional observer, projection, store or refresh lifecycle is needed.
    func posterImageScope(movieStore: MovieStore, userStore: UserStore) -> PosterImageScope {
        let context = Self.liveContext(movieStore: movieStore, userStore: userStore,
                                       personalActivationID: personalActivationID)
        return PosterImageScope(identity: context.clubImageIdentity) { [weak self] in
            guard let self else { return false }
            return Self.liveContext(movieStore: movieStore, userStore: userStore,
                personalActivationID: self.personalActivationID) == context
        }
    }
}
