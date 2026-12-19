internal import SwiftUI

extension AppShellView {
    func consume(_ command: AppShellNavigationCommand?) {
        guard let command else { return }
        navigation.acknowledge(commandID: command.id)
        guard command.context == movieStore.ratingWriteContext else {
            reportUnavailableHomeCommand(command.intent)
            return
        }
        if case .club(let request) = command.intent,
           request.context != clubHomeModel.contextProvider?() {
            reportUnavailableHomeCommand(command.intent)
            return
        }
        if case .club(let request) = command.intent, request.action == .yearInReview {
            let entry = YearInReviewClubHandoff(navigation: navigation, home: clubHomeModel, movies: movieStore)
            entry.start(request, using: ratingHandoff) { open in
                afterClosingSheet { open() }
            }
            return
        }
        guard admitDraftCommand(command.intent) else { return }
        if case .club(let request) = command.intent, request.action == .startRatingRun {
            startRatingContinuation(request)
            return
        }
        ratingHandoff.request {
            guard admitDraftCommand(command.intent) else { return }
            afterClosingSheet {
                guard movieStore.ratingWriteContext == command.context else {
                    reportUnavailableHomeCommand(command.intent)
                    return
                }
                let intent: AppNavigationIntent
                if case .club(let request) = command.intent {
                    switch resolveHomeAction(request) {
                    case .navigate(let resolved): intent = resolved
                    case .unavailable(let message):
                        navigation.feedbackMessage = message
                        clubHomeModel.refresh()
                        return
                    }
                } else {
                    intent = command.intent
                }
                if navigation.apply(intent, context: command.context),
                   case .discover = intent {
                    ContentOnboarding.trackSearchOpened(forGroupId: command.context.groupId)
                }
            }
        }
    }

    private func reportUnavailableHomeCommand(_ intent: AppNavigationIntent) {
        guard case .club = intent else { return }
        navigation.feedbackMessage = "Gruppe oder Profil wurde geändert. Bitte öffne die Aktion erneut im Club."
        clubHomeModel.refresh()
    }

    func openPresentation(_ presentation: AppShellPresentation) {
        let context = movieStore.ratingWriteContext
        ratingHandoff.request {
            afterClosingSheet {
                guard movieStore.ratingWriteContext == context else { return }
                if presentation == .quickStart {
                    guard quickStartCoordinator.claim(windowID: windowID, hasSeenQuickStart: false) else { return }
                }
                navigation.presentation = presentation
            }
        }
    }

    /// Root sheets finish their real dismissal before another presentation is assigned.
    func afterClosingSheet(_ operation: @escaping () -> Void, onCancel: (() -> Void)? = nil) {
        cancelSheetHandoff()
        if lastPresentation != nil {
            afterSheetDismissal = operation
            afterSheetCancellation = onCancel
            navigation.presentation = nil
        } else {
            navigation.presentation = nil
            operation()
        }
    }

    func sheetDidDismiss() {
        let dismissedPresentation = lastPresentation
        if lastPresentation == .quickStart {
            hasSeenQuickStart = true
            if movieStore.currentGroupId == nil, userStore.currentGroupId == nil {
                movieStore.launchSelection?.finishQuickStartLocally(memberID: userStore.selectedUser?.id)
            }
            quickStartCoordinator.release(windowID: windowID)
        }
        lastPresentation = nil
        let operation = afterSheetDismissal
        afterSheetDismissal = nil
        afterSheetCancellation = nil
        if case .rating(let request)? = dismissedPresentation {
            ratingHandoff.didDismiss(id: request.id)
        }
        operation?()
        coordinateStartup()
    }

    func finishQuickStart(then operation: (() -> Void)? = nil) {
        // Preserve the old key/rule: following any entrance completes Quickstart.
        hasSeenQuickStart = true
        cancelSheetHandoff()
        afterSheetDismissal = operation
        navigation.presentation = nil
    }

    func cancelSheetHandoff() {
        let cancellation = afterSheetCancellation
        afterSheetDismissal = nil
        afterSheetCancellation = nil
        cancellation?()
    }

    func handleLibraryAction(_ action: MovieLibraryAction) {
        switch action {
        case .search: navigation.request(.discover(focusSearch: true))
        case .members: openPresentation(.users)
        case .groups: openPresentation(.groups)
        case .rate(let request): navigation.request(.rating(request))
        }
    }

    func handleContextAction(_ action: ClubContextAction) {
        switch action {
        case .groups: openPresentation(.groups)
        case .members: openPresentation(.users)
        case .activity: navigation.request(.activity)
        }
    }

    func refreshCollection() async {
        let context = movieStore.ratingWriteContext
        let current = await Self.awaitUserPull(isCurrent: { [movieStore, navigation] in
            navigation.context == context && movieStore.ratingWriteContext == context
        }, request: onRefresh)
        if current, hasAppeared { clubHomeModel.refresh() }
    }

    /// Once the window accepts a gesture, its single refresh must outlive
    /// the transient SwiftUI refresh control, including during tab changes.
    static func awaitUserPull(
        isCurrent: @escaping @MainActor () -> Bool,
        request: @escaping @MainActor () async -> Void
    ) async -> Bool {
        guard !Task.isCancelled, isCurrent() else { return false }
        let pull = Task { @MainActor in
            guard isCurrent() else { return false }
            await request()
            return true
        }
        let returned = await pull.value
        return returned && isCurrent()
    }
}
