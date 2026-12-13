internal import SwiftUI

extension AppShellView {
    // Both presentation and inbox readiness must use the same resolved choice.
    private var quickStartCompleted: Bool {
        hasSeenQuickStart || movieStore.launchSelection?.hasCompletedQuickStart == true
    }

    var canProcessPush: Bool {
        hasAppeared && isReady && quickStartCompleted && quickStartCoordinator.owner == nil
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
        reminderOpeningSession = nil
        pushInbox.release(windowID: windowID)
    }

    func coordinateStartup() {
        guard hasAppeared, isReady else { return }
        if !quickStartCompleted {
            if navigation.presentation == nil,
               quickStartCoordinator.claim(windowID: windowID, hasSeenQuickStart: quickStartCompleted) {
                navigation.presentation = .quickStart
            }
            return
        }
        drainPushInbox()
    }

    func contextChanged(_ context: MovieRatingWriteContext) {
        guard navigation.context != context else { return }
        let interruptedReminder = activePush?.personalReminder
        if let request = activePush {
            if request.personalReminder != nil {
                pushNavigation.cancel()
                finishPush(request, context: nil,
                    message: "Die Gruppe wurde während des Öffnens geändert. Bitte öffne die persönliche Erinnerung erneut.")
            } else { returnPushClaim(request) }
        }
        ratingHandoff.cancelPending()
        cancelSheetHandoff()
        navigation.activate(context: context)
        if let interruptedReminder {
            reminderRecovery = interruptedReminder
            navigation.feedbackMessage = "Die Gruppe wurde während des Öffnens geändert. Wähle die passende Gruppe und das Profil und starte das Öffnen erneut."
        }
        ContentOnboarding.updateCompletionFlagIfNeeded(for: onboarding)
        // A push adopts its activation synchronously before this observer. All
        // other changes invalidate the outstanding generation, including A -> B -> A.
    }

    func drainPushInbox() {
        // Local snapshot readiness is independent from splash and Quickstart.
        // Unknown data stays buffered; a completed failed read can be explained.
        if pushInbox.nextRequest?.personalReminder != nil,
           !movieNightStore.isLoaded, movieNightStore.localPersistenceError == nil { return }
        guard canProcessPush, activePush == nil,
              let request = pushInbox.claim(windowID: windowID, isReady: canProcessPush) else { return }
        activePush = request
        reminderOpeningSession = pushInbox.reminderOpenings.session(for: request,
            movies: movieStore, users: userStore, nights: movieNightStore, owner: reminderOpeningOwner)
        let accepted = pushInbox.handoffForPush(request: request, windowID: windowID, then: {
            afterClosingSheet({ commitPush(request) }, onCancel: { returnPushClaim(request) })
        }, onCancel: { returnPushClaim(request) })
        if !accepted { activePush = nil }
    }

    func returnPushClaim(_ request: AppPushInbox.Request, waitingForRefresh: Bool = false) {
        guard activePush?.id == request.id else { return }
        // The claim stays recoverable across both checkpoint and sheet-dismissal waits.
        activePush = nil
        reminderOpeningSession = nil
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
                if let session = reminderOpeningSession {
                    return session.adoptingActivation { activatePushGroup(group) }
                }
                return activatePushGroup(group)
            }, complete: { context, message in
                finishPush(request, context: context, message: message)
            }, admission: { stage in
                guard request.personalReminder != nil else { return nil }
                guard activePush?.id == request.id, let session = reminderOpeningSession else {
                    return "Diese persönliche Erinnerung muss erneut geöffnet werden."
                }
                return session.check(stage)
            })
    }

    private func activatePushGroup(_ group: GroupContext) -> MovieRatingWriteContext {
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
    }
}
