import Foundation

extension CloudKitGroupStore {
    /// Mutations finish their existing discovery through the app's shared owner.
    /// Standalone stores retain their previous explicit refresh behavior.
    func refreshFollowingMutation() async -> GroupDiscoveryResult {
        if let refreshAfterMutation {
            if let result = await refreshAfterMutation() { return result }
            var superseded = discovery
            superseded.isCurrent = false
            return superseded
        }
        return await refresh()
    }
}
