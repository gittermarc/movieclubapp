import Foundation

extension AppShellState {
    struct ActivityFeedback {
        let requestID: UUID
        let context: MovieRatingWriteContext
        let message: String
    }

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
                pendingActivityFeedback = nil
                feedbackMessage = message ?? "Diese persönliche Erinnerung muss erneut geöffnet werden."
                return nil
            }
            let issue = session.check(.afterRefresh)
            failure = message ?? issue
        }
        if let failure {
            pendingActivityFeedback = nil
            feedbackMessage = failure
            return session?.needsProfileSelection == true ? request.personalReminder : nil
        }
        guard let target, target == movies.ratingWriteContext, context == target else { return nil }
        let resolution = AppPushTargetResolver.resolve(request, context: target,
            watchedIDs: Set(movies.movies.map(\.id)), backlogIDs: Set(movies.backlogMovies.map(\.id)),
            eventIDs: Set(nights.events(for: request.groupID).map(\.id)),
            personalReminderVerified: request.personalReminder != nil)
        applyPushResolution(resolution, requestID: request.id, context: target)
        return nil
    }

    func applyPushResolution(_ resolution: AppPushTargetResolver.Resolution, requestID: UUID,
                             context target: MovieRatingWriteContext) {
        guard context == target else { return }
        if let destination = resolution.destination { apply(destination, context: target) }
        if let rating = resolution.rating { apply(.rating(rating), context: target) }
        // Opening the feed and presenting the root alert in the same update
        // can interrupt the navigation. Only the mounted feed releases this notice.
        if resolution.destination == .activity, let message = resolution.feedback {
            feedbackMessage = nil
            pendingActivityFeedback = ActivityFeedback(requestID: requestID, context: target, message: message)
        } else {
            pendingActivityFeedback = nil
            feedbackMessage = resolution.feedback
        }
    }

    func showActivityFeedback(requestID: UUID, current: MovieRatingWriteContext) {
        guard let notice = pendingActivityFeedback, notice.requestID == requestID else { return }
        pendingActivityFeedback = nil
        guard notice.context == current, context == current, selectedTab == .club,
              clubPath == [.activity], feedbackMessage == nil else { return }
        feedbackMessage = notice.message
    }
}
