import Foundation
import Combine

/// One app-owned, serial read boundary. Windows supply intents; stores retain
/// their writers, journals and local data independently of these read requests.
@MainActor
final class AppRefreshCoordinator: ObservableObject {
    @Published private(set) var lastResult: AppRefreshResult?
    @Published private(set) var isRefreshing = false
    var didComplete: ((AppRefreshResult) -> Void)?

    var services: AppRefreshServices?
    let maxAutomaticRetries: Int
    var runtimeID = UUID()
    var contextGeneration = UUID()
    var boundContext: MovieRatingWriteContext?
    var workerTask: Task<Void, Never>?
    var activeBatch: AppRefreshBatch?
    var pendingBatch: AppRefreshBatch?
    var scheduledTask: Task<Void, Never>?
    var automaticRetryTask: Task<Void, Never>?
    var retryAttempt = 0
    var pendingRatingRetryContext: MovieRatingWriteContext?
    var lastNetworkAvailability: Bool?
    var pendingLegacyAction: (@MainActor @Sendable () async -> Void)?
    var legacyWaiters: [CheckedContinuation<Void, Never>] = []
    var isRunningLegacy = false

    init(services: AppRefreshServices? = nil, maxAutomaticRetries: Int = 2) {
        self.services = services
        self.maxAutomaticRetries = max(0, maxAutomaticRetries)
        lastNetworkAvailability = services?.networkIsAvailable()
    }

    func configure(services: AppRefreshServices) {
        cancelAll()
        self.services = services
        boundContext = nil
        lastNetworkAvailability = services.networkIsAvailable()
        contextDidChange(services.currentContext())
    }

    /// Alignment is synchronous with movie activation, before another reader
    /// can run for the new activation or display another selected profile.
    func contextDidChange(_ context: MovieRatingWriteContext) {
        guard boundContext != context else { return }
        boundContext = context
        if pendingRatingRetryContext != context { pendingRatingRetryContext = nil }
        contextGeneration = UUID()
        cancelRetry()
        retryAttempt = 0
        services?.invalidateReads()
        services?.alignContext(context)
        discardPendingBatch()
    }

    /// Cancels debounce/retry work without abandoning a caller's active read.
    func cancelPending() {
        scheduledTask?.cancel()
        scheduledTask = nil
        cancelRetry()
        pendingLegacyAction = nil
        finishLegacyWaitersIfIdle()
    }

    /// A non-cancellable service is drained before the next pass can start.
    func cancelAll() {
        cancelPending()
        runtimeID = UUID()
        contextGeneration = UUID()
        services?.invalidateReads()
        services?.invalidateDiscovery()
        pendingRatingRetryContext = nil
        discardPendingBatch()
    }

    func publish(_ result: AppRefreshResult) {
        lastResult = result
        didComplete?(result)
    }

    func setRefreshing(_ value: Bool) { isRefreshing = value }

    func superseded(_ context: MovieRatingWriteContext) -> AppRefreshResult {
        AppRefreshResult(context: context, status: .superseded)
    }
}

@MainActor
final class AppRefreshBatch {
    let context: MovieRatingWriteContext
    let runtimeID: UUID
    let contextGeneration: UUID
    var requiresFreshRead: Bool
    var retriesPendingRatings: Bool
    var ratingsFlushed = false
    var waiters: [AppRefreshWaiter] = []

    init(context: MovieRatingWriteContext, reason: AppRefreshReason, runtimeID: UUID, contextGeneration: UUID) {
        self.context = context
        self.runtimeID = runtimeID
        self.contextGeneration = contextGeneration
        requiresFreshRead = reason.requiresFreshRead
        retriesPendingRatings = reason == .settingsRetry
    }

    func includes(_ reason: AppRefreshReason) -> Bool {
        reason != .routingChanged && (!reason.requiresFreshRead || requiresFreshRead) &&
        (reason != .settingsRetry || (retriesPendingRatings && !ratingsFlushed))
    }

    func merge(_ reason: AppRefreshReason) {
        requiresFreshRead = requiresFreshRead || reason.requiresFreshRead
        retriesPendingRatings = retriesPendingRatings || reason == .settingsRetry
    }
}

@MainActor
struct AppRefreshWaiter {
    let id: UUID
    let continuation: CheckedContinuation<AppRefreshResult, Never>
}
