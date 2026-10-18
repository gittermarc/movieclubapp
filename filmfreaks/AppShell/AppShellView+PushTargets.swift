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
        AppPushNavigationServices(
            resolveGroup: { try await groupStore.resolveAccessiblePushGroup($0) },
            refresh: { context in
                guard movieStore.ratingWriteContext == context, !Task.isCancelled else { return }
                await movieStore.refreshFromCloud(force: true, waitForCurrentRefresh: true)
                guard movieStore.ratingWriteContext == context, !Task.isCancelled else { return }
                await userStore.refreshFromCloud(force: true, waitForCurrentRefresh: true)
                guard movieStore.ratingWriteContext == context, !Task.isCancelled else { return }
                await movieNightStore.refreshFromCloud(groupId: context.groupId, force: true, waitForCurrentRefresh: true)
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
