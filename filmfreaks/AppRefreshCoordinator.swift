//
//  AppRefreshCoordinator.swift
//  filmfreaks
//
//  Created by Marc Fechner on 19.02.26.
//

import Foundation
internal import SwiftUI
import Combine

/// Coalesces app-resume refresh triggers into a single in-flight refresh.
///
/// Goals:
/// - Debounce rapid `.active` toggles (app switching, share sheets, etc.)
/// - Never run two refresh cascades in parallel
/// - If a refresh is requested while one is running, run exactly one more afterwards
@MainActor
final class AppRefreshCoordinator: ObservableObject {

    private var scheduledTask: Task<Void, Never>?
    private var inFlightTask: Task<Void, Never>?

    private var rerunRequested: Bool = false
    private var latestAction: (@MainActor @Sendable () async -> Void)?

    /// Triggers a refresh cascade, coalescing repeated calls.
    func triggerRefresh(
        debounceSeconds: TimeInterval = 0.35,
        action: @escaping @MainActor @Sendable () async -> Void
    ) {
        latestAction = action

        scheduledTask?.cancel()
        scheduledTask = Task { @MainActor [weak self] in
            guard let self else { return }

            if debounceSeconds > 0 {
                let ns = UInt64(debounceSeconds * 1_000_000_000)
                do {
                    try await Task.sleep(nanoseconds: ns)
                } catch {
                    return
                }
            }

            guard !Task.isCancelled else { return }
            await self.runLatestOrQueue()
        }
    }

    /// Cancels a pending debounced refresh trigger (does not cancel an in-flight refresh).
    func cancelPending() {
        scheduledTask?.cancel()
        scheduledTask = nil
        rerunRequested = false
    }

    /// Pull-to-refresh joins the app-owned cascade and waits for its real
    /// completion. Repeated requests share one task and at most one queued pass.
    func refreshNow(action: @escaping @MainActor @Sendable () async -> Void) async {
        scheduledTask?.cancel()
        scheduledTask = nil
        latestAction = action
        let task = startOrQueue()
        if let task { await task.value }
    }

    private func runLatestOrQueue() async {
        _ = startOrQueue()
    }

    private func startOrQueue() -> Task<Void, Never>? {
        guard latestAction != nil else { return nil }
        if let inFlightTask {
            rerunRequested = true
            return inFlightTask
        }

        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            defer { self.inFlightTask = nil }
            repeat {
                self.rerunRequested = false
                guard let action = self.latestAction else { break }
                await action()
            } while self.rerunRequested && !Task.isCancelled
        }
        inFlightTask = task
        return task
    }
}
