#if DEBUG && targetEnvironment(simulator)
internal import SwiftUI

/// The two film sheets each keep their own task. Only the transport is injectable
/// in an isolated simulator. Statistics uses its existing separate client.
nonisolated struct PersonSheetTestClient: Sendable {
    let load: @MainActor @Sendable (Int) async throws -> TMDbPersonDetails
}

private nonisolated struct PersonSheetTestClientKey: EnvironmentKey {
    static let defaultValue: PersonSheetTestClient? = nil
}

extension EnvironmentValues {
    var personSheetTestClient: PersonSheetTestClient? {
        get { self[PersonSheetTestClientKey.self] }
        set { self[PersonSheetTestClientKey.self] = newValue }
    }
}
#endif
