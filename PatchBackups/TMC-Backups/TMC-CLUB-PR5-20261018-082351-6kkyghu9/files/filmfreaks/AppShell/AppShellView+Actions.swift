internal import SwiftUI

extension AppShellView {
    func consume(_ command: AppShellNavigationCommand?) {
        guard let command else { return }
        navigation.acknowledge(commandID: command.id)
        guard command.context == movieStore.ratingWriteContext else { return }
        ratingHandoff.request {
            afterClosingSheet {
                guard movieStore.ratingWriteContext == command.context else { return }
                if navigation.apply(command.intent, context: command.context),
                   case .discover = command.intent {
                    ContentOnboarding.trackSearchOpened(forGroupId: command.context.groupId)
                }
            }
        }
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
        if lastPresentation == .quickStart {
            hasSeenQuickStart = true
            quickStartCoordinator.release(windowID: windowID)
        }
        lastPresentation = nil
        let operation = afterSheetDismissal
        afterSheetDismissal = nil
        afterSheetCancellation = nil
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
        let groupID = movieStore.currentGroupId
        await withTaskGroup(of: Void.self) { tasks in
            tasks.addTask { await movieStore.refreshFromCloud(force: true) }
            tasks.addTask { await userStore.refreshFromCloud(force: true) }
            tasks.addTask { await movieNightStore.refreshFromCloud(groupId: groupID, force: true) }
            await tasks.waitForAll()
        }
    }
}
