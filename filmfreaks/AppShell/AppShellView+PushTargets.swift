import Foundation

extension AppShellView {
    /// Recheck editors in every window after each async stage. A newly opened
    /// editor receives the same real checkpoint/close contract as the first one.
    func protectPushTransition(_ request: AppPushInbox.Request, operation: @escaping @MainActor () -> Void) {
        guard activePush?.id == request.id, canProcessPush else { returnPushClaim(request); return }
        let accepted = pushInbox.handoffForPush(request: request, windowID: windowID, then: {
            afterClosingSheet({
                guard activePush?.id == request.id, canProcessPush else { returnPushClaim(request); return }
                operation()
            }, onCancel: { returnPushClaim(request) })
        }, onCancel: { returnPushClaim(request) })
        if !accepted { returnPushClaim(request) }
    }

    var livePushServices: AppPushNavigationServices {
        var resolutionTicket: GroupDiscoveryTicket?
        return AppPushNavigationServices(
            resolveGroup: { groupID in
                let ticket = groupStore.discoveryTicket
                let group = try await groupStore.resolveAccessiblePushGroup(groupID)
                try groupStore.requireCurrentGroupAccess(ticket)
                resolutionTicket = ticket
                return group
            },
            refresh: { context in
                guard movieStore.ratingWriteContext == context, !Task.isCancelled else { return }
                await movieStore.refreshFromCloud(force: true, waitForCurrentRefresh: true)
                guard movieStore.ratingWriteContext == context, !Task.isCancelled else { return }
                await userStore.refreshFromCloud(force: true, waitForCurrentRefresh: true)
                guard movieStore.ratingWriteContext == context, !Task.isCancelled else { return }
                await movieNightStore.refreshFromCloud(groupId: context.groupId, force: true, waitForCurrentRefresh: true)
            },
            isGroupResolutionCurrent: {
                guard let ticket = resolutionTicket else { return false }
                return groupStore.isCurrent(ticket)
            },
            didActivateGroup: {
                // The protected synchronous activation may persist its freshly verified routing.
                // Adopt only that local revision; subsequent account/context changes invalidate it.
                guard let resolved = resolutionTicket else { return }
                let current = groupStore.discoveryTicket
                guard current.requestID == resolved.requestID,
                      current.runtimeID == resolved.runtimeID else { return }
                resolutionTicket = GroupDiscoveryTicket(requestID: resolved.requestID,
                    runtimeID: resolved.runtimeID, contextRevision: current.contextRevision)
            }
        )
    }

    func finishPush(_ request: AppPushInbox.Request, context: MovieRatingWriteContext?, message: String?) {
        guard activePush?.id == request.id, hasAppeared else { return }
        if let context, context == movieStore.ratingWriteContext, navigation.context == context {
            let resolution = AppPushTargetResolver.resolve(request, context: context,
                watchedIDs: Set(movieStore.movies.map(\.id)), backlogIDs: Set(movieStore.backlogMovies.map(\.id)),
                eventIDs: Set(movieNightStore.events(for: request.groupID).map(\.id)))
            navigation.apply(resolution.destination, context: context)
            if let rating = resolution.rating { navigation.apply(.rating(rating), context: context) }
            navigation.feedbackMessage = resolution.feedback
        } else if let message {
            // An inaccessible group never replaces the active group or exposes its cache.
            navigation.feedbackMessage = message
        }
        activePush = nil
        pushInbox.complete(requestID: request.id, windowID: windowID)
    }
}
