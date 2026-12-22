internal import SwiftUI

/// Lives in the existing window-owned settingsPath; there is no nested stack or on-open read.
struct SettingsSyncDetailsView: View {
    var body: some View {
        List {
            SettingsSyncContentView(style: .details)
            SettingsRecoverySectionView()
        }
        .listStyle(.insetGrouped)
        .settingsSurface()
        .navigationTitle("iCloud & Gruppen")
        .navigationBarTitleDisplayMode(.inline)
        .appShellUITestRefreshControls()
    }
}
