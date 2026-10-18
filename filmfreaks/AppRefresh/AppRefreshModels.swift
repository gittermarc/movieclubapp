import Foundation

nonisolated enum AppRefreshReason: String, Sendable {
    case startup, appActivation, groupActivation, pullToRefresh, settingsRetry
    case groupsVisible, groupsRetry, shareAccepted, networkReconnect, accountChanged, push, automaticRetry, routingChanged

    var requiresFreshRead: Bool {
        switch self {
        case .startup, .appActivation, .groupsVisible: return false
        default: return true
        }
    }
}

nonisolated enum AppRefreshDomain: String, Hashable, Sendable {
    case movies, members, movieNights, goals
}

nonisolated enum AppRefreshStatus: Equatable, Sendable {
    case succeeded, localOnly, blocked, failed, superseded
}

struct AppRefreshResult: Equatable {
    let context: MovieRatingWriteContext
    var status: AppRefreshStatus
    var discovery: GroupDiscoveryResult? = nil
    var domains: [AppRefreshDomain: DomainRefreshResult] = [:]
    var problem: GroupDiscoveryFailure? = nil

    var isSuccessful: Bool { status == .succeeded || status == .localOnly }
}

@MainActor
struct AppRefreshServices {
    let currentContext: @MainActor () -> MovieRatingWriteContext
    let discover: @MainActor () async -> GroupDiscoveryResult
    let isDiscoveryCurrent: @MainActor (GroupDiscoveryTicket) -> Bool
    let alignContext: @MainActor (MovieRatingWriteContext) -> Void
    let flushPending: @MainActor (MovieRatingWriteContext, Bool) -> Void
    let refreshMovies: @MainActor (MovieRatingWriteContext, Bool) async -> DomainRefreshResult
    let refreshMembers: @MainActor (MovieRatingWriteContext, Bool) async -> DomainRefreshResult
    let refreshMovieNights: @MainActor (MovieRatingWriteContext, Bool) async -> DomainRefreshResult
    let refreshGoals: @MainActor (MovieRatingWriteContext) async -> DomainRefreshResult
    let invalidateReads: @MainActor () -> Void
    let networkIsAvailable: @MainActor () -> Bool
    var sleep: @MainActor (TimeInterval) async throws -> Void = { seconds in
        try await Task.sleep(nanoseconds: UInt64(max(0, seconds) * 1_000_000_000))
    }
    var invalidateDiscovery: @MainActor () -> Void = {}
}
