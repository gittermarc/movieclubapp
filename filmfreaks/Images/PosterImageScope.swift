import Foundation
internal import SwiftUI

/// Consumer admission is separate from the public URL/size bitmap cache key.
/// Owners supply their actual activation and a synchronous live validity gate.
nonisolated struct PosterImageScope: Sendable {
    let identity: String
    let isCurrent: @MainActor @Sendable () -> Bool
}

private nonisolated struct PosterImageScopeKey: EnvironmentKey {
    static let defaultValue: PosterImageScope? = nil
}

extension EnvironmentValues {
    var posterImageScope: PosterImageScope? {
        get { self[PosterImageScopeKey.self] }
        set { self[PosterImageScopeKey.self] = newValue }
    }
}
