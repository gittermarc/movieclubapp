import Combine
import Foundation
internal import SwiftUI

/// An optional, app-owned service. Previews and isolated hosts do not acquire a
/// live service by rendering a picker.
nonisolated struct MovieSelectionMetadataEnvironment: Sendable {
    let service: MoviePlanningEnrichmentService
    let groups: CloudKitGroupStore?
}

private nonisolated struct MovieSelectionMetadataKey: EnvironmentKey {
    static let defaultValue: MovieSelectionMetadataEnvironment? = nil
}

extension EnvironmentValues {
    var movieSelectionMetadata: MovieSelectionMetadataEnvironment? {
        get { self[MovieSelectionMetadataKey.self] }
        set { self[MovieSelectionMetadataKey.self] = newValue }
    }
}
