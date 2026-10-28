import Foundation

extension AppShellView {
    func chooseReminderProfile() {
        guard let reminderRecovery else { return }
        navigation.feedbackMessage = nil
        openPresentation(movieStore.currentGroupId == reminderRecovery.payload.groupID ? .users : .groups)
    }

    func reopenPersonalReminder() {
        guard let reminderRecovery else { return }
        self.reminderRecovery = nil
        navigation.feedbackMessage = nil
        // A new explicit request gets a new lease, while delegate duplicates
        // retain their original delivery identity and cannot navigate again.
        pushInbox.retryPersonalReminder(reminderRecovery)
        drainPushInbox()
    }

    func reminderAdmissionMessage(for request: AppPushInbox.Request) -> String? {
        guard request.personalReminder != nil else { return nil }
        guard let session = reminderOpeningSession else {
            return "Diese persönliche Erinnerung muss erneut geöffnet werden."
        }
        return session.check(.afterRefresh)
    }
}
