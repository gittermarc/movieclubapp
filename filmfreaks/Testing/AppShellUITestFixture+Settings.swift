#if DEBUG
import Foundation

extension AppShellUITestFixture {
    /// Seed the existing Store fields, without replacing Settings or invoking a cloud service.
    func prepareSettingsErrorData() {
        guard AppShellUITestConfiguration.usesSettingsErrorData else { return }
        movieStore.currentGroupName = "Shell-Gruppe A"
        movieStore.pendingCloudChangesCount = 2
        movieStore.lastCloudSyncError = [
            "Sammlung: isolierter Testfehler.",
            "Routingdetails der aktuellen Gruppe.",
            "Netzwerkdetails des letzten Abrufs.",
            "Letzte Zeile des Sammlungsfehlers."
        ].joined(separator: "\n")
        userStore.lastCloudSyncErrorMessage = [
            "Mitglieder: isolierter Testfehler.",
            "Letzte Zeile des Mitgliederfehlers."
        ].joined(separator: "\n")
    }
}
#endif
