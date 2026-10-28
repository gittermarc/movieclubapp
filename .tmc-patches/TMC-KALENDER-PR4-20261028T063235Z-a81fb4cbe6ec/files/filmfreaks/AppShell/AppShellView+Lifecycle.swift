internal import SwiftUI

extension AppShellView {
    var canProcessPush: Bool {
        hasAppeared && isReady && hasSeenQuickStart && quickStartCoordinator.owner == nil
            && navigation.presentation != .quickStart && lastPresentation != .quickStart && !pushInbox.deliveryPaused
    }

    func appear() {
        hasAppeared = true
        ratingDraftCatalog.bind(movieStore: movieStore, userStore: userStore)
        activityModel.bind(movieStore: movieStore, movieNightStore: movieNightStore,
                           userStore: userStore, displaySettings: displaySettings)
        clubHomeModel.bind(movieStore: movieStore, movieNightStore: movieNightStore,
                           userStore: userStore, goalsStore: goalsStore,
                           displaySettings: displaySettings, activityModel: activityModel)
        let home = clubHomeModel
        ratingContinuation.bind(movieStore: movieStore, userStore: userStore, handoff: ratingHandoff, navigation: navigation,
                                contextProvider: { [weak home] in home?.contextProvider?() })
        pushInbox.handoffs.register(windowID: windowID, coordinator: ratingHandoff)
        navigation.activate(context: movieStore.ratingWriteContext)
        ContentOnboarding.updateCompletionFlagIfNeeded(for: onboarding)
        coordinateStartup()
        onLocalSetup()
    }

    func disappear() {
        hasAppeared = false
        ratingContinuation.stop()
        ratingDraftCatalog.stop()
        clubHomeModel.stop()
        pushInbox.handoffs.unregister(windowID: windowID)
        quickStartCoordinator.release(windowID: windowID)
        ratingHandoff.cancelPending()
        pushNavigation.cancel()
        cancelSheetHandoff()
        activePush = nil
        pushInbox.release(windowID: windowID)
    }

    func coordinateStartup() {
        guard hasAppeared, isReady else { return }
        if !hasSeenQuickStart {
            if navigation.presentation == nil,
               quickStartCoordinator.claim(windowID: windowID, hasSeenQuickStart: hasSeenQuickStart) {
                navigation.presentation = .quickStart
            }
            return
        }
        drainPushInbox()
    }

    func contextChanged(_ context: MovieRatingWriteContext) {
        guard navigation.context != context else { return }
        if let request = activePush { returnPushClaim(request) }
        ratingHandoff.cancelPending()
        cancelSheetHandoff()
        navigation.activate(context: context)
        ContentOnboarding.updateCompletionFlagIfNeeded(for: onboarding)
        // A push adopts its activation synchronously before this observer. All
        // other changes invalidate the outstanding generation, including A -> B -> A.
    }

    func drainPushInbox() {
        guard canProcessPush, activePush == nil,
              let request = pushInbox.claim(windowID: windowID, isReady: canProcessPush) else { return }
        activePush = request
        let accepted = pushInbox.handoffForPush(request: request, windowID: windowID, then: {
            afterClosingSheet({ commitPush(request) }, onCancel: { returnPushClaim(request) })
        }, onCancel: { returnPushClaim(request) })
        if !accepted { activePush = nil }
    }

    func returnPushClaim(_ request: AppPushInbox.Request, waitingForRefresh: Bool = false) {
        guard activePush?.id == request.id else { return }
        // The claim stays recoverable across both checkpoint and sheet-dismissal waits.
        activePush = nil
        pushNavigation.cancel()
        pushInbox.release(windowID: windowID, pauseDelivery: hasAppeared, waitingForRefresh: waitingForRefresh)
    }

    func commitPush(_ request: AppPushInbox.Request) {
        guard activePush?.id == request.id, canProcessPush else {
            activePush = nil
            pushInbox.release(windowID: windowID)
            return
        }
        pushNavigation.start(request: request, initialContext: movieStore.ratingWriteContext,
            services: pushServices ?? livePushServices,
            currentContext: { movieStore.ratingWriteContext },
            protect: { operation in protectPushTransition(request, operation: operation) },
            activate: { group in
                // Resolution is read-only. Adopt verified routing only after the
                // coordinator has checked this request's original activation.
                GroupContextStore.upsert(group)
                if movieStore.currentGroupId != group.id {
                    movieStore.activateGroup(id: group.id, name: group.name, refresh: false)
                } else if movieStore.currentGroupName != group.name {
                    movieStore.currentGroupName = group.name
                }
                userStore.loadUsers(forGroupId: group.id, refresh: false)
                let context = movieStore.ratingWriteContext
                navigation.activate(context: context)
                return context
            }, complete: { context, message in
                finishPush(request, context: context, message: message)
            })
    }
}
