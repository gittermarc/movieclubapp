import Combine
import Foundation

extension RatingDraftCatalogModel {
    func bind(movieStore: MovieStore, userStore: UserStore) {
        let identities = [ObjectIdentifier(movieStore), ObjectIdentifier(userStore)]
        guard boundSourceIDs != identities else { return }
        stop()
        boundSourceIDs = identities
        profileActivationID = UUID()
        scopeProvider = { [weak self, weak movieStore, weak userStore] in
            guard let self, let movieStore, let userStore,
                  movieStore.cacheLoadErrors[movieStore.groupKey(movieStore.currentGroupId)] == nil,
                  let member = userStore.selectedUser,
                  RatingDraftContextResolver.context(groupId: movieStore.currentGroupId,
                    userGroupId: userStore.currentGroupId, selectedUser: member, members: userStore.users,
                    movieId: movieStore.ratingWriteContext.activationID,
                    writeContext: movieStore.ratingWriteContext) != nil else { return nil }
            let watched = Set(movieStore.movies.map(\.id)).subtracting(Set(movieStore.backlogMovies.map(\.id)))
            return RatingDraftCatalogScope(allowedMovieIDs: watched, groupId: movieStore.currentGroupId,
                reviewerId: member.id, writeContext: movieStore.ratingWriteContext,
                profileActivationID: self.profileActivationID,
                memberGroupActivationID: userStore.groupActivationID)
        }
        observe(movieStore.$currentGroupId.removeDuplicates(), retiresProfile: true)
        observe(movieStore.$movies)
        observe(movieStore.$backlogMovies)
        // The first activation can follow binding without changing the group,
        // users or selection. The new activation is part of the read scope.
        observe(userStore.$groupActivationID.removeDuplicates())
        observe(userStore.$selectedUser.map { $0?.id }.removeDuplicates(), retiresProfile: true)
        observe(userStore.$users, retiresProfile: true)
        update(scope: scopeProvider?())
    }

    private func observe<P: Publisher>(_ publisher: P, retiresProfile: Bool = false) where P.Failure == Never {
        publisher.dropFirst().sink { [weak self] _ in
            self?.sourceWillChange(retiresProfile: retiresProfile)
        }.store(in: &sourceObservations)
    }
}
