import Foundation

extension AppShellState {
    /// Only the coordinator's verified group activation can rebase an opening.
    /// Use the same routing store and notification center as discovery.
    func activatePushGroup(_ group: GroupContext, movies: MovieStore, users: UserStore,
                           groups: CloudKitGroupStore, session: MovieNightReminderOpeningSession?) -> MovieRatingWriteContext {
        @MainActor func adopt() -> MovieRatingWriteContext {
            GroupContextStore.upsert(group, defaults: groups.defaults, notificationCenter: groups.notifications)
            if movies.currentGroupId != group.id {
                movies.activateGroup(id: group.id, name: group.name, refresh: false)
            } else if movies.currentGroupName != group.name {
                movies.currentGroupName = group.name
            }
            users.loadUsers(forGroupId: group.id, refresh: false)
            let current = movies.ratingWriteContext
            activate(context: current)
            return current
        }
        if let session { return session.adoptingActivation(adopt) }
        return adopt()
    }

    /// Verify the actual delivery, then resolve against the current stores
    /// and apply the result without an intervening suspension. The view owns
    /// the claim and any explicit recovery presentation.
    func finishPush(_ request: AppPushInbox.Request, context target: MovieRatingWriteContext?, message: String?,
                    movies: MovieStore, nights: MovieNightStore,
                    session: MovieNightReminderOpeningSession?) -> MovieNightReminderOpeningContext? {
        var failure = message
        if target != nil, let origin = request.personalReminder {
            guard let session, session.origin == origin else {
                feedbackMessage = message ?? "Diese persönliche Erinnerung muss erneut geöffnet werden."
                return nil
            }
            let issue = session.check(.afterRefresh)
            failure = message ?? issue
        }
        if let failure {
            feedbackMessage = failure
            return session?.needsProfileSelection == true ? request.personalReminder : nil
        }
        guard let target, target == movies.ratingWriteContext, context == target else { return nil }
        let resolution = AppPushTargetResolver.resolve(request, context: target,
            watchedIDs: Set(movies.movies.map(\.id)), backlogIDs: Set(movies.backlogMovies.map(\.id)),
            eventIDs: Set(nights.events(for: request.groupID).map(\.id)),
            personalReminderVerified: request.personalReminder != nil)
        if let destination = resolution.destination { apply(destination, context: target) }
        if let rating = resolution.rating { apply(.rating(rating), context: target) }
        feedbackMessage = resolution.feedback
        return nil
    }
}
