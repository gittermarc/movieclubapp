import Foundation

extension FilmfreaksLiveAppEnvironment {
    func installPlanningDeliveryAdmission() {
        let movies = movieStore
        let users = userStore
        let nights = movieNightStore
        let groups = groupStore
        nights.cloudSyncCoordinator?.planningAdmission = { [weak movies, weak users, weak nights, weak groups] records in
            guard let movies, let users, let nights, nights.isLoaded, let groups,
                  let first = records.first, users.selectedUser?.id == first.actorID,
                  movies.ratingWriteContext.groupId == first.groupID,
                  records.allSatisfy({ record in
                      record.actorID == first.actorID && record.groupID == first.groupID
                          && nights.planningRecords.contains { $0.id == record.id && $0.sourceRemoved != true }
                  }) else {
                throw MovieNightPlanningError.invalidContext
            }
            let authority = MovieNightPlanningAuthority(movies: movies, users: users, nights: nights, groups: groups)
            try await authority.verifyAccess()
            return authority
        }
        nights.cloudSyncCoordinator?.pollAdmission = { [weak movies, weak users, weak nights, weak groups] records in
            guard let movies, let users, let nights, nights.isLoaded, let groups,
                  let first = records.first, users.selectedUser?.id == first.actorID,
                  movies.ratingWriteContext.groupId == first.groupID,
                  records.allSatisfy({ record in
                      record.actorID == first.actorID && record.groupID == first.groupID
                          && nights.pollRecords.contains { $0.groupID == record.groupID
                              && $0.id == record.id && $0.sourceRemoved != true }
                  }) else { throw MovieNightPollError.invalidContext }
            let authority = MovieNightPlanningAuthority(movies: movies, users: users, nights: nights, groups: groups)
            try await authority.verifyAccess()
            return authority
        }
    }
}
