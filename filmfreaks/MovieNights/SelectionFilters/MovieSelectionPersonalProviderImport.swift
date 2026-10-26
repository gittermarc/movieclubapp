import Foundation

nonisolated enum MovieSelectionPersonalProviderImport {
    /// Called only by the explicit import button. Reads the existing store and
    /// returns a copy; neither the regional setting nor preferences are written.
    static func selection(current: MovieSelectionStreamingFilter,
                          defaults: UserDefaults = DataSafetyRuntime.defaults,
                          preferences: WatchProviderPreferencesStore = .init()) -> MovieSelectionStreamingFilter {
        var copy = current
        if copy.normalizedRegionCode == nil {
            let stored = defaults.string(forKey: WatchProvidersRegionSettings.storageKey) ?? ""
            copy.regionCode = WatchProvidersRegionSettings.effectiveRegionCode(from: stored)
                ?? WatchProvidersRegionSettings.deviceRegionCode()
        }
        guard let region = copy.normalizedRegionCode else { return copy }
        copy.providerIDs = preferences.preferredProviderIDs(regionCode: region)
        copy.enabled = true
        return copy
    }
}
