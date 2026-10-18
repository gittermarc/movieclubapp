import Foundation
internal import SwiftUI

nonisolated struct MemberAvatarImageClient: Sendable {
    let fileURL: @MainActor @Sendable (UUID, String?) -> URL
    let images: CachedImageClient

    static let live = MemberAvatarImageClient(fileURL: { member, group in
        // Same storage path, resolved for the current runtime rather than a
        // singleton that may have been created before a late isolation lock.
        GroupScopedStorage.memberAvatarURL(root: GroupScopedStorage.applicationSupportRootURL(),
                                          groupId: group, memberId: member)
    }, cache: .shared)

    init(fileURL: @escaping @MainActor @Sendable (UUID, String?) -> URL,
         cache: MemberAvatarImageCache,
         observe: (@MainActor @Sendable (CachedImageRequest, CachedImageState) -> Void)? = nil) {
        self.fileURL = fileURL
        images = CachedImageClient(load: { url, target in
            guard let target else { throw URLError(.badURL) }
            return .bitmap(try await cache.image(for: url, target: target))
        }, observe: observe)
    }
}

private nonisolated struct MemberAvatarImageClientKey: EnvironmentKey {
    static let defaultValue = MemberAvatarImageClient.live
}

extension EnvironmentValues {
    var memberAvatarImageClient: MemberAvatarImageClient {
        get { self[MemberAvatarImageClientKey.self] }
        set { self[MemberAvatarImageClientKey.self] = newValue }
    }
}
