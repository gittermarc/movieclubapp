internal import SwiftUI

/// Values keep the tab's subpages in the window-owned navigation path.
nonisolated enum SettingsDestination: Hashable, Sendable {
    case appearance
    case hiddenRecommendations
    case streamingRegion
    case preferredProviders
    case collectionExport
    case syncDetails
    case collectionRecovery
    case attribution
}

/// Row and destination use the same window capability. A sheet has no shell path.
@MainActor
enum SettingsHost {
    case compatibility
    case window(AppShellState, CollectionExportDependencies)

    func sections(matching query: String) -> [SettingsSearchSection] {
        switch self {
        case .compatibility: return SettingsSearchSection.matching(query, includesExport: false)
        case .window: return SettingsSearchSection.matching(query)
        }
    }
}

struct SettingsDestinationView: View {
    @MovieDetailTheme private var theme
    let destination: SettingsDestination
    let host: SettingsHost

    @ViewBuilder
    var body: some View {
        switch destination {
        case .appearance: AppearanceSettingsView()
        case .hiddenRecommendations: SettingsHiddenRecommendationsView()
        case .streamingRegion: WatchProvidersRegionPickerView()
        case .preferredProviders: WatchProviderPreferencesView()
        case .collectionExport:
            if case .window(let navigation, let dependencies) = host {
                CollectionExportDestination(navigation: navigation, dependencies: dependencies)
            } else {
                ContentUnavailableView("Export nicht verfügbar", systemImage: "doc")
                    .foregroundStyle(theme.text)
                    .background((theme.palette?.canvas ?? .clear).ignoresSafeArea())
            }
        case .syncDetails: SettingsSyncDetailsView()
        case .collectionRecovery: MovieCacheRecoveryView()
        case .attribution: TMDbAttributionPrivacyView()
        }
    }
}
