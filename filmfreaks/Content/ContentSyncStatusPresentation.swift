import Foundation

nonisolated struct ContentSyncStatusPresentation: Equatable, Sendable {
    let shouldShow: Bool
    let iconName: String
    let labelText: String

    static func make(
        isConnected: Bool,
        isSyncing: Bool,
        pendingChangesCount: Int,
        lastError: String?
    ) -> ContentSyncStatusPresentation {
        let hasError = lastError?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
        let pendingCount = max(0, pendingChangesCount)
        if !isConnected {
            return Self(
                shouldShow: true,
                iconName: "wifi.slash",
                labelText: "Offline – Änderungen werden später synchronisiert"
            )
        }
        if isSyncing {
            return Self(shouldShow: true, iconName: "arrow.triangle.2.circlepath", labelText: "Synchronisiere …")
        }
        if pendingCount > 0 {
            let pendingText = pendingCount == 1 ? "1 Änderung ausstehend" : "\(pendingCount) Änderungen ausstehend"
            return Self(
                shouldShow: true,
                iconName: hasError ? "exclamationmark.triangle" : "clock.arrow.circlepath",
                labelText: hasError ? "\(pendingText) – Sync-Problem" : pendingText
            )
        }
        if hasError {
            return Self(
                shouldShow: true,
                iconName: "exclamationmark.triangle",
                labelText: "Sync-Problem – Details in Einstellungen"
            )
        }
        return Self(shouldShow: false, iconName: "checkmark.circle", labelText: "")
    }
}
