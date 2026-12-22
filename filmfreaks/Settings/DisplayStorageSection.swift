internal import SwiftUI

struct DisplayStorageSection: View {
    @MovieDetailTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        SettingsSection("Lokaler Speicher") {
            if displaySettings.hasStorageError {
                Label("Die Darstellungsdatei ist nicht verfügbar. Änderungen sind möglicherweise nur bis zum Beenden der App sichtbar.",
                      systemImage: "exclamationmark.triangle")
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("appearance.storageError")
                Button("Erneut versuchen") {
                    displaySettings.retrySavingIfNeeded()
                }
                .frame(minHeight: 44)
                .accessibilityIdentifier("appearance.storageRetry")
            }

            if let status = displaySettings.launchProbe {
                Text(message(for: status))
                    .foregroundStyle(theme.metadata)
                    .font(.footnote)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("appearance.launchProbe.\(status.rawValue)")
            }
        }
    }

    private func message(for status: DefaultsLaunchProbe.Status) -> String {
        switch status {
        case .firstLaunch:
            return "Beim nächsten vollständigen Appstart prüfen wir, ob iOS den Prüfwert behalten hat."
        case .confirmed:
            return "iOS hat den Prüfwert vom letzten Appstart wieder geliefert."
        case .mismatch:
            return "Der iOS-Prüfwert fehlt oder weicht ab. Andere Einstellungen können verloren gehen. Die Darstellung wird zusätzlich in einer eigenen Datei gesichert."
        case .fileError:
            return "Die Prüfdatei ist nicht verfügbar. Die Speicherung durch iOS konnte nicht geprüft werden."
        case .sameProcess:
            return "Die Prüfung erfordert einen vollständigen Neustart der App."
        }
    }
}
