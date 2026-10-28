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
        AppPushNavigationServices.live(
            groupStore: groupStore,
            currentContext: { movieStore.ratingWriteContext },
            refresh: { context in
                guard let appRefresh else {
                    return AppRefreshResult(context: context, status: .superseded)
                }
                return await appRefresh(.push, context)
            },
            onFailure: { error in
                guard shouldRetryPush(after: error) else { return false }
                if let request = activePush { returnPushClaim(request, waitingForRefresh: true) }
                return true
            }
        )
    }

    private func shouldRetryPush(after error: Error) -> Bool {
        if let error = error as? AppPushNavigationError {
            switch error {
            case .noPermission, .unknownGroup: return false
            case .temporarilyUnavailable: return true
            }
        }
        if let error = error as? GroupDiscoveryFailure {
            switch error.kind {
            case .permissionDenied, .missing, .account: return false
            case .temporary, .other, .superseded: return true
            }
        }
        return true
    }

    func finishPush(_ request: AppPushInbox.Request, context: MovieRatingWriteContext?, message: String?) {
        guard activePush?.id == request.id, hasAppeared else { return }
        let reminderMessage = context == nil ? nil : reminderAdmissionMessage(for: request)
        if let failure = message ?? reminderMessage {
            navigation.feedbackMessage = failure
            if reminderOpeningSession?.needsProfileSelection == true {
                reminderRecovery = request.personalReminder
            }
        } else if let context, context == movieStore.ratingWriteContext, navigation.context == context {
            let resolution = AppPushTargetResolver.resolve(request, context: context,
                watchedIDs: Set(movieStore.movies.map(\.id)), backlogIDs: Set(movieStore.backlogMovies.map(\.id)),
                eventIDs: Set(movieNightStore.events(for: request.groupID).map(\.id)),
                personalReminderVerified: request.personalReminder != nil)
            if let destination = resolution.destination { navigation.apply(destination, context: context) }
            if let rating = resolution.rating { navigation.apply(.rating(rating), context: context) }
            navigation.feedbackMessage = resolution.feedback
        }
        activePush = nil
        reminderOpeningSession = nil
        pushInbox.complete(requestID: request.id, windowID: windowID)
    }
}
