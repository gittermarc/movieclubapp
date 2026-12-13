internal import SwiftUI

#if DEBUG
import Foundation

/// Injects local reads into the same app-owned coordination boundary used in Live.
/// No CloudKit container, retry clock or network request is created by this adapter.
extension AppShellUITestFixture {
    func makeRefreshCoordinator() -> AppRefreshCoordinator {
        let coordinator = AppRefreshCoordinator(services: AppRefreshServices(
            currentContext: { [unowned self] in self.movieStore.ratingWriteContext },
            discover: { [unowned self] in
                self.coordinatedRefreshCount += 1
                return await self.groupStore.refresh()
            },
            isDiscoveryCurrent: { [unowned self] in self.groupStore.isCurrent($0) },
            alignContext: { [unowned self] context in
                self.userStore.activate(context: context)
                self.movieNightStore.activate(context: context)
                self.goalsStore.activate(context: context)
            },
            flushPending: { [unowned self] _, retryRatings in
                self.flushPendingCount += 1
                if retryRatings { self.retryRatingsCount += 1 }
            },
            refreshMovies: { [unowned self] context, _ in
                self.activeMovieReadCount += 1
                self.peakMovieReadCount = max(self.peakMovieReadCount, self.activeMovieReadCount)
                defer { self.activeMovieReadCount -= 1 }
                await self.refreshGate.wait()
                guard !Task.isCancelled, self.movieStore.ratingWriteContext == context else { return .superseded }
                return .succeeded
            },
            refreshMembers: { [unowned self] context, force in
                guard AppShellUITestReminders.isEnabled else { return .succeeded }
                return await self.userStore.refreshFromCloudResult(context: context, force: force)
            },
            refreshMovieNights: { [unowned self] context, force in
                guard AppShellUITestReminders.isEnabled else { return .succeeded }
                return await self.movieNightStore.refreshFromCloudResult(context: context, force: force)
            },
            refreshGoals: { [unowned self] context in
                guard self.movieStore.ratingWriteContext == context else { return .superseded }
                self.completedDomainRefreshCount += 1
                return .succeeded
            },
            invalidateReads: {},
            networkIsAvailable: { [unowned self] in self.fixtureNetworkAvailable },
            // Reconnect/account actions explicitly release local failures. The fixture
            // never substitutes timing-based sleeps for an observable completion gate.
            sleep: { _ in throw CancellationError() }
        ))
        if AppShellUITestReminders.isEnabled {
            coordinator.didComplete = { [weak self] result in
                guard let self, result.isSuccessful else { return }
                self.pushInbox.resumeDeliveryAfterRefresh()
                self.personalReminders?.owner.requestReconcile()
            }
        }
        return coordinator
    }

    func requestRefresh(_ reason: AppRefreshReason, context: MovieRatingWriteContext) async -> AppRefreshResult {
        if reason == .push && AppShellUITestReminders.isEnabled { pushRefreshCount += 1 }
        let result = await refreshCoordinator.request(reason: reason, context: context)
        if movieStore.ratingWriteContext == context { refreshStatus = result.status.fixtureValue }
        return result
    }

    func prepareRefreshTesting() async {
        guard AppShellUITestConfiguration.appRefreshScenario != nil else { return }
        refreshCoordinator.contextDidChange(movieStore.ratingWriteContext)
        _ = await requestRefresh(.startup, context: movieStore.ratingWriteContext)
    }

    func reconnectForTesting() {
        discoveryReader.recover()
        fixtureNetworkAvailable = true
        refreshCoordinator.networkDidChange(isConnected: true)
    }

    func accountReadyForTesting() {
        discoveryReader.recover()
        groupStore.invalidateDiscoverySession()
        refreshCoordinator.accountDidChange()
    }

    func updateRefreshStatus(_ result: AppRefreshResult?) {
        if let result, result.context == movieStore.ratingWriteContext {
            refreshStatus = result.status.fixtureValue
        }
    }
}

private nonisolated struct AppShellUITestRefreshReleaseKey: EnvironmentKey {
    static let defaultValue: (@MainActor @Sendable () -> Void)? = nil
}

extension EnvironmentValues {
    var appShellUITestRefreshRelease: (@MainActor @Sendable () -> Void)? {
        get { self[AppShellUITestRefreshReleaseKey.self] }
        set { self[AppShellUITestRefreshReleaseKey.self] = newValue }
    }
}

private struct AppShellUITestRefreshControlsModifier: ViewModifier {
    @Environment(\.appShellUITestRefreshRelease) private var release

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom) {
            if AppShellUITestConfiguration.appRefreshScenario != nil, let release {
                Button("Test-Aktualisierung freigeben", action: release)
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("shell.fixture.refresh.release")
                    .padding(6)
                    .frame(maxWidth: .infinity)
                    .background(.bar)
            }
        }
    }
}

private extension AppRefreshStatus {
    var fixtureValue: String {
        switch self {
        case .succeeded: "succeeded"
        case .localOnly: "localOnly"
        case .blocked: "blocked"
        case .failed: "failed"
        case .superseded: "superseded"
        }
    }
}

/// Cancellation-aware, manually releasable gate for actual coordinator domain work.
@MainActor
final class AppShellUITestRefreshGate {
    private var isHeld = false
    private var waiters: [UUID: CheckedContinuation<Void, Never>] = [:]

    func hold() { isHeld = true }

    func release() {
        isHeld = false
        let pending = Array(waiters.values)
        waiters.removeAll()
        for waiter in pending { waiter.resume() }
    }

    func wait() async {
        guard isHeld, !Task.isCancelled else { return }
        let token = UUID()
        await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                if !isHeld || Task.isCancelled { continuation.resume() }
                else { waiters[token] = continuation }
            }
        } onCancel: {
            Task { @MainActor [weak self] in self?.waiters.removeValue(forKey: token)?.resume() }
        }
    }
}
#endif

extension View {
    @ViewBuilder
    func appShellUITestRefreshControls() -> some View {
        #if DEBUG
        modifier(AppShellUITestRefreshControlsModifier())
        #else
        self
        #endif
    }
}
