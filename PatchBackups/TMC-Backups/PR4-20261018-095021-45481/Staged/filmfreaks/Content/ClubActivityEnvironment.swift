internal import SwiftUI

private nonisolated struct ClubActivityModelKey: EnvironmentKey {
    static let defaultValue: ContentActivityPreviewModel? = nil
}

extension EnvironmentValues {
    /// One shared projection per window. Standalone legacy entry points keep a
    /// local fallback, so previews never require additional domain dependencies.
    var clubActivityModel: ContentActivityPreviewModel? {
        get { self[ClubActivityModelKey.self] }
        set { self[ClubActivityModelKey.self] = newValue }
    }
}
