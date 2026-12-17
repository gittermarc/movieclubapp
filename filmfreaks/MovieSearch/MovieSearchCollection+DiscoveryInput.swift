import Foundation

extension MovieSearchCollection {
    func discoveryInput(defaults: UserDefaults) -> MovieSearchDiscoveryInput {
        let preferences = discoveryPreferences(defaults: defaults)
        let request = MovieSearchDiscoveryInput.request(watched: watched, backlog: backlog,
            region: preferences.region, providers: preferences.providers)
        return MovieSearchDiscoveryInput(request: request)
    }

    func discoveryPreferences(defaults: UserDefaults) -> MovieSearchDiscoveryPreferences {
        let stored = defaults.string(forKey: WatchProvidersRegionSettings.storageKey) ?? ""
        let region = WatchProvidersRegionSettings.effectiveRegionCode(from: stored)
            ?? WatchProvidersRegionSettings.deviceRegionCode()
        let providers = WatchProviderPreferencesStore(defaults: defaults).preferredProviderIDs(regionCode: region)
        return MovieSearchDiscoveryPreferences(region: region, providers: providers)
    }
}

nonisolated struct MovieSearchDiscoveryPreferences: Equatable, Sendable {
    let region: String?
    let providers: Set<Int>
}
