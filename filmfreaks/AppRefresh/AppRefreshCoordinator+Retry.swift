import Foundation

extension AppRefreshCoordinator {
    func cancelRetry() {
        automaticRetryTask?.cancel()
        automaticRetryTask = nil
    }

    func scheduleRetryIfNeeded(_ result: AppRefreshResult, batch: AppRefreshBatch) {
        let problem: GroupDiscoveryFailure?
        if result.status == .failed {
            problem = result.problem
        } else if result.status == .succeeded, result.discovery?.phase == .partial {
            problem = result.discovery?.problems.first { $0.kind == .temporary || $0.kind == .other }
        } else {
            problem = nil
        }
        guard let problem, problem.kind == .temporary || problem.kind == .other,
              retryAttempt < maxAutomaticRetries, let services,
              services.networkIsAvailable(), isCurrent(batch) else { return }
        cancelRetry()
        retryAttempt += 1
        let attempt = retryAttempt
        let delay = max(problem.retryAfter ?? 0, min(30, pow(2, Double(attempt - 1))))
        automaticRetryTask = Task { @MainActor [weak self] in
            do { try await services.sleep(delay) }
            catch { return }
            guard let self, !Task.isCancelled, self.isCurrent(batch), services.networkIsAvailable() else { return }
            self.automaticRetryTask = nil
            _ = await self.request(reason: .automaticRetry, context: batch.context, retryPendingRatings: batch.retriesPendingRatings && !batch.ratingsFlushed)
        }
    }

    func networkDidChange(isConnected: Bool) {
        let wasConnected = lastNetworkAvailability
        lastNetworkAvailability = isConnected
        guard isConnected else {
            cancelRetry()
            return
        }
        guard wasConnected == false, let services else { return }
        retryAttempt = 0
        let eventRuntimeID = runtimeID
        let eventContextGeneration = contextGeneration
        let context = services.currentContext()
        Task { @MainActor [weak self] in
            guard let self, self.runtimeID == eventRuntimeID,
                  self.contextGeneration == eventContextGeneration,
                  self.lastNetworkAvailability == true, services.networkIsAvailable(),
                  services.currentContext() == context else { return }
            _ = await self.request(reason: .networkReconnect, context: context)
        }
    }

    func accountDidChange() {
        cancelRetry()
        retryAttempt = 0
        runtimeID = UUID()
        services?.invalidateReads()
        services?.invalidateDiscovery()
        discardPendingBatch()
        guard let services else { return }
        let eventRuntimeID = runtimeID
        let eventContextGeneration = contextGeneration
        let context = services.currentContext()
        Task { @MainActor [weak self] in
            guard let self, self.runtimeID == eventRuntimeID,
                  self.contextGeneration == eventContextGeneration,
                  services.currentContext() == context else { return }
            _ = await self.request(reason: .accountChanged, context: context)
        }
    }
}
