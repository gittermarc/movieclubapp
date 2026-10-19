import Foundation

extension MovieSearchCollection {
    /// Reads the existing owners before delayed SwiftUI preference/collection
    /// observers run. This closure does not capture a retained search view/model.
    var liveDiscoveryInput: MovieSearchDiscoveryInput {
        discoveryInput(defaults: DataSafetyRuntime.defaults)
    }

    func discoveryInput(defaults: UserDefaults) -> MovieSearchDiscoveryInput {
        let stored = defaults.string(forKey: WatchProvidersRegionSettings.storageKey) ?? ""
        let region = WatchProvidersRegionSettings.effectiveRegionCode(from: stored)
            ?? WatchProvidersRegionSettings.deviceRegionCode()
        return MovieSearchDiscoveryInput(request: MovieDiscoveryRequest(
            existingWatched: watched, existingBacklog: backlog,
            localWatchedKeys: Set(watched.map(MovieSearchMapper.key(for:))),
            localBacklogKeys: Set(backlog.map(MovieSearchMapper.key(for:))), regionCode: region,
            preferredProviderIDs: WatchProviderPreferencesStore(defaults: defaults).preferredProviderIDs(regionCode: region)))
    }
}
