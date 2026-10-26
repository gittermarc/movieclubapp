internal import SwiftUI

extension AppShellView {
    var canProcessPush: Bool {
        hasAppeared && isReady && hasSeenQuickStart && quickStartCoordinator.owner == nil
            && navigation.presentation != .quickStart && lastPresentation != .quickStart && !pushInbox.deliveryPaused
    }

    func appear() {
        hasAppeared = true
        activityModel.bind(movieStore: movieStore, movieNightStore: movieNightStore,
                           userStore: userStore, displaySettings: displaySettings)
        clubHomeModel.bind(movieStore: movieStore, movieNightStore: movieNightStore,
                           userStore: userStore, goalsStore: goalsStore,
                           displaySettings: displaySettings, activityModel: activityModel)
        pushInbox.handoffs.register(windowID: windowID, coordinator: ratingHandoff)
        navigation.activate(context: movieStore.ratingWriteContext)
        ContentOnboarding.updateCompletionFlagIfNeeded(for: onboarding)
        coordinateStartup()
    }

    func disappear() {
        hasAppeared = false
        clubHomeModel.stop()
        pushInbox.handoffs.unregister(windowID: windowID)
        quickStartCoordinator.release(windowID: windowID)
        ratingHandoff.cancelPending()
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
        // The push that caused this activation has already been committed below.
        // Other context changes invalidate captured navigation but never the section.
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

    func returnPushClaim(_ request: AppPushInbox.Request) {
        guard activePush?.id == request.id else { return }
        // The claim stays recoverable across both checkpoint and sheet-dismissal waits.
        activePush = nil
        pushInbox.release(windowID: windowID, pauseDelivery: hasAppeared)
    }

    func commitPush(_ request: AppPushInbox.Request) {
        guard activePush?.id == request.id, canProcessPush else {
            activePush = nil
            pushInbox.release(windowID: windowID)
            return
        }
        let groupID = request.groupID
        if let context = GroupContextStore.context(forGroupId: groupID) {
            if movieStore.currentGroupId != context.id {
                movieStore.activateGroup(id: context.id, name: context.name, refresh: false)
            } else if movieStore.currentGroupName != context.name {
                movieStore.currentGroupName = context.name
            }
        } else if movieStore.currentGroupId != groupID {
            movieStore.activateGroup(id: groupID, name: nil, refresh: false)
        }
        userStore.loadUsers(forGroupId: groupID)
        let activation = movieStore.ratingWriteContext
        navigation.activate(context: activation)
        navigation.apply(.activity, context: activation)
        activePush = nil
        pushInbox.complete(requestID: request.id, windowID: windowID)
        Task { @MainActor in
            await groupStore.refresh()
            guard movieStore.ratingWriteContext == activation else { return }
            await movieStore.refreshFromCloud(force: true)
            guard movieStore.ratingWriteContext == activation else { return }
            await userStore.refreshFromCloud(force: true)
            guard movieStore.ratingWriteContext == activation else { return }
            await movieNightStore.refreshFromCloud(groupId: groupID, force: true)
        }
    }
}
