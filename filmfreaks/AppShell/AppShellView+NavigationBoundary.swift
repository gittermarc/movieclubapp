internal import SwiftUI

extension AppShellView {
    var contextHeader: some View {
        let context = movieStore.ratingWriteContext
        let show = presentationAction
        return AppShellHeaderView(onSettings: { show(.settings) }) {
            ClubContextHeaderView { action in
                guard movieStore.ratingWriteContext == context else { return }
                handleContextAction(action)
            }
        }
    }

    var navigationAction: AppNavigationAction {
        let context = movieStore.ratingWriteContext
        let store = movieStore
        let state = navigation
        return AppNavigationAction { intent in
            guard store.ratingWriteContext == context, state.context == context else {
                if case .club = intent {
                    state.feedbackMessage = "Gruppe oder Profil wurde geändert. Bitte öffne die Aktion erneut im Club."
                }
                return
            }
            state.request(intent)
        }
    }

    var presentationAction: (AppShellPresentation) -> Void {
        let context = movieStore.ratingWriteContext
        return { presentation in
            guard movieStore.ratingWriteContext == context, navigation.context == context else { return }
            openPresentation(presentation)
        }
    }

    var contextTransitionAction: AppContextTransitionAction {
        let context = movieStore.ratingWriteContext
        return AppContextTransitionAction(cancellable: { operation, onCancel in
            guard hasAppeared, movieStore.ratingWriteContext == context else { onCancel(); return }
            pushInbox.handoffs.request({
                guard hasAppeared, movieStore.ratingWriteContext == context else { onCancel(); return }
                operation()
            }, onCancel: onCancel)
        })
    }
}
