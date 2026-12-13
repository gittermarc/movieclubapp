#if DEBUG
internal import SwiftUI

@MainActor
struct AppShellUITestReminderStatus: View {
    @ObservedObject var reminders: AppShellUITestReminders
    @ObservedObject private var reconciler: MovieNightReminderReconciler
    @ObservedObject private var permissions: NotificationsPermissionManager

    init(reminders: AppShellUITestReminders) {
        self.reminders = reminders
        _reconciler = ObservedObject(wrappedValue: reminders.reconciler)
        _permissions = ObservedObject(wrappedValue: reminders.permissions)
    }

    var body: some View {
        HStack(spacing: 2) {
            Text(reminders.isReady ? "ready" : "preparing")
                .accessibilityIdentifier("shell.fixture.reminders.ready")
            Text("\(reminders.desiredCount)")
                .accessibilityIdentifier("shell.fixture.reminders.desired")
            Text("\(reminders.receiptCount)")
                .accessibilityIdentifier("shell.fixture.reminders.receipts")
            Text("\(reconciler.state.confirmedPending.count)")
                .accessibilityIdentifier("shell.fixture.reminders.pending")
            Text("\(reminders.permissionRequests)")
                .accessibilityIdentifier("shell.fixture.reminders.prompts")
            Text("\(reminders.settingsOpenCount)")
                .accessibilityIdentifier("shell.fixture.reminders.settings")
        }
        .font(.system(size: 5))
    }
}
#endif
