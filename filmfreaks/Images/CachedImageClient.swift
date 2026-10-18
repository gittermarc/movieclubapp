import Foundation
internal import SwiftUI

nonisolated struct CachedImageRequest: Equatable, Sendable {
    let url: URL?
    let target: ImagePixelSize?
    let scale: CGFloat
    let identity: String?
}

nonisolated enum CachedImageResult: Sendable {
    case data(Data)
    case bitmap(PreparedImageBitmap)
}

nonisolated enum CachedImageState: String, Sendable {
    case empty, loading, success, failure
}

/// Observers receive only phases accepted by the current consumer. The explicit
/// local fixture uses this seam without exposing technical labels in the app.
nonisolated struct CachedImageClient: Sendable {
    let load: @Sendable (URL, ImagePixelSize?) async throws -> CachedImageResult
    var observe: (@MainActor @Sendable (CachedImageRequest, CachedImageState) -> Void)?

    static let live = CachedImageClient(store: .shared)

    init(store: ImageCacheStore) {
        load = { url, target in
            if let target { return .bitmap(try await store.preparedImage(for: url, target: target)) }
            return .data(try await store.data(for: url))
        }
        observe = nil
    }

    init(load: @escaping @Sendable (URL, ImagePixelSize?) async throws -> CachedImageResult,
         observe: (@MainActor @Sendable (CachedImageRequest, CachedImageState) -> Void)? = nil) {
        self.load = load
        self.observe = observe
    }
}

private nonisolated struct CachedImageClientKey: EnvironmentKey {
    static let defaultValue = CachedImageClient.live
}

extension EnvironmentValues {
    var cachedImageClient: CachedImageClient {
        get { self[CachedImageClientKey.self] }
        set { self[CachedImageClientKey.self] = newValue }
    }
}
