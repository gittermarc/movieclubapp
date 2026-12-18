internal import SwiftUI

/// Values keep the tab's subpages in the window-owned navigation path.
nonisolated enum SettingsDestination: Hashable, Sendable {
    case appearance
    case hiddenRecommendations
    case streamingRegion
    case preferredProviders
    case syncDetails
    case collectionRecovery
    case attribution
}

struct SettingsDestinationView: View {
    let destination: SettingsDestination

    @ViewBuilder
    var body: some View {
        switch destination {
        case .appearance: AppearanceSettingsView()
        case .hiddenRecommendations: SettingsHiddenRecommendationsView()
        case .streamingRegion: WatchProvidersRegionPickerView()
        case .preferredProviders: WatchProviderPreferencesView()
        case .syncDetails: SettingsSyncDetailsView()
        case .collectionRecovery: MovieCacheRecoveryView()
        case .attribution: TMDbAttributionPrivacyView()
        }
    }
}
