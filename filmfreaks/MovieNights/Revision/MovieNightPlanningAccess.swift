import Foundation
internal import SwiftUI

/// Explicit injection for isolated fixtures/hosts. Live views use the existing
/// authoritative group adapter when no override is supplied.
nonisolated struct MovieNightPlanningAccess: Sendable {
    let authorization: @MainActor @Sendable (MovieRatingWriteContext) -> GroupDiscoveryTicket?
    let verify: @MainActor @Sendable (MovieRatingWriteContext) async throws -> Void

    @MainActor func authority(movies: MovieStore, users: UserStore, nights: MovieNightStore) -> MovieNightPlanningAuthority {
        MovieNightPlanningAuthority(movies: movies, users: users, nights: nights,
            authorization: authorization, verify: verify)
    }
}

private nonisolated struct MovieNightPlanningAccessKey: EnvironmentKey {
    static let defaultValue: MovieNightPlanningAccess? = nil
}

extension EnvironmentValues {
    var movieNightPlanningAccess: MovieNightPlanningAccess? {
        get { self[MovieNightPlanningAccessKey.self] }
        set { self[MovieNightPlanningAccessKey.self] = newValue }
    }
}
