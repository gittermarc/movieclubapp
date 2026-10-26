import Foundation

extension FilmfreaksLiveAppEnvironment {
    func installPlanningDeliveryAdmission() {
        let movies = movieStore
        let users = userStore
        let nights = movieNightStore
        let groups = groupStore
        let priorBlock = nights.planningIsBlocked
        nights.filmFinalizationIsBlocked = priorBlock ?? { _, _ in false }
        nights.planningIsBlocked = { [weak nights] group, event in
            if nights?.finalizationBlocksTarget(groupID: group, eventID: event) == true { return true }
            return try priorBlock?(group, event) ?? false
        }
        nights.cloudSyncCoordinator?.finalizationTransport = nights.pollFinalizationCloud
        nights.cloudSyncCoordinator?.finalizationAdmission = { [weak movies, weak users, weak nights, weak groups] plan in
            guard let movies, let users, let nights, let groups,
                  movies.ratingWriteContext.groupId == plan.groupID, users.selectedUser?.id == plan.actorID,
                  nights.pollFinalizations.contains(where: { $0.plan == plan && !$0.targetRemoved && !$0.isRetired }),
                  let poll = nights.pollsByGroup[plan.groupID]?.first(where: { $0.id == plan.pollID }),
                  try poll.finalizationPlan() == plan else { throw MovieNightPollError.invalidContext }
            let authority = MovieNightPlanningAuthority(movies: movies, users: users, nights: nights, groups: groups)
            authority.finalizationSource = try authority.bindFinalization(plan)
            try await authority.verifyAccess()
            return authority
        }
        nights.cloudSyncCoordinator?.finalizationIsConfirmed = { [weak nights] plan in
            nights?.pollFinalizations.contains { $0.plan == plan && $0.phase == .resolved && !$0.cloudPending && !$0.isRetired } == true
        }
        nights.cloudSyncCoordinator?.finalizationDidSync = { [weak nights] plan, poll, authority in
            guard let nights else { throw MovieNightPollError.invalidContext }
            try await nights.acknowledgePollFinalization(plan, poll: poll, authority: authority)
        }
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
            try authority.bindFilmPollDelivery(records)
            try await authority.verifyAccess()
            return authority
        }
    }
}
