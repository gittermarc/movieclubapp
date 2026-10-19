internal import SwiftUI

/// Lives in the existing window-owned settingsPath; there is no nested stack or on-open read.
struct SettingsSyncDetailsView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        List {
            SettingsSyncContentView(style: .details)
            SettingsRecoverySectionView()
        }
        .listStyle(.insetGrouped)
        .navigationTitle("iCloud & Gruppen")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(displaySettings.preferredColorScheme)
        .tint(displaySettings.tintColor)
        .appShellUITestRefreshControls()
    }
}
