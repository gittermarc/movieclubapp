internal import SwiftUI

extension View {
    /// Opt-in evidence inside the actual modal's accessibility tree. Its owner,
    /// dismissal and navigation callbacks remain the production implementation.
    @ViewBuilder
    func appShellUITestStartupStatus(pushInbox: AppPushInbox) -> some View {
        #if DEBUG
        if AppShellUITestConfiguration.holdsStartupCompletion {
            self.safeAreaInset(edge: .top) {
                AppShellUITestStartupSheetStatus(pushInbox: pushInbox)
            }
        } else {
            self
        }
        #else
        self
        #endif
    }
}

#if DEBUG
@MainActor
private struct AppShellUITestStartupSheetStatus: View {
    @ObservedObject var pushInbox: AppPushInbox
    @ObservedObject private var quickstart = AppQuickStartCoordinator.shared

    var body: some View {
        HStack(spacing: 4) {
            Text("\(pushInbox.pendingCount)")
                .accessibilityIdentifier("shell.fixture.startup.sheet.pendingPushCount")
            Text(quickstart.owner == nil ? "none" : "owned")
                .accessibilityIdentifier("shell.fixture.startup.sheet.quickstartOwner")
        }
        .font(.caption2)
        .accessibilityElement(children: .contain)
    }
}
#endif
