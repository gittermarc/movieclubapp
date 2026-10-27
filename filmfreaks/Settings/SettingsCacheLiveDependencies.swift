import Foundation

@MainActor
extension SettingsCacheViewModel {
    static func forCurrentRuntime() -> SettingsCacheViewModel {
        // Do not initialize live singletons, defaults or resource roots in fixtures.
        guard DataSafetyRuntime.allowsLiveServices else {
            return SettingsCacheViewModel(service: SettingsCacheService(
                read: { .init(bytes: 0, status: .failed, failedReads: 1) },
                clear: {}
            ))
        }
        return SettingsCacheViewModel(service: SettingsCacheLiveDependencies.service)
    }
}

@MainActor
private enum SettingsCacheLiveDependencies {
    static let service: SettingsCacheService = {
        let root = SettingsCacheSizeCalculator.defaultCachesDirectory
        let worker = SettingsCacheSizeWorker(read: {
            guard DataSafetyRuntime.allowsLiveServices else { return .failed }
            return SettingsCacheSizeCalculator(cachesDirectory: root).measure()
        })
        return SettingsCacheService(
            read: {
                guard DataSafetyRuntime.allowsLiveServices else { return .failed }
                return await worker.measure()
            },
            clear: {
                guard DataSafetyRuntime.allowsLiveServices else { return }
                await ImageCacheStore.shared.removeAll()
                await MemberAvatarImageCache.shared.removeAll()
                await TMDbMetadataCacheFileStore().removeAll()
                URLCache.shared.removeAllCachedResponses()
            }
        )
    }()
}
