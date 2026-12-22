#if DEBUG
import Foundation

/// Only the explicitly selected isolated shell fixture can construct this clock.
/// Time advances by controls; no real-time polling or service is involved.
@MainActor
final class AppShellUITestMovieNightClock {
    var now: Date
    let start: Date
    let end: Date
    let calendar = AppShellUITestClubData.calendar
    private var waiters: [UUID: CheckedContinuation<Void, any Error>] = [:]

    /// Read by the isolated theme comparison only. Replacing the pending sleep changes its ID.
    var pendingBoundaryID: UUID? { waiters.count == 1 ? waiters.keys.first : nil }
    private(set) var waitCount = 0

    static func makeIfRequested() -> AppShellUITestMovieNightClock? {
        guard AppShellUITestConfiguration.usesAcceptanceData || (AppShellUITestConfiguration.usesClubHomeData
              && AppShellUITestConfiguration.clubScenario.hasPrefix("night-")) else { return nil }
        return AppShellUITestMovieNightClock()
    }

    private init() {
        start = AppShellUITestClubData.now.addingTimeInterval(11 * 3_600 + 1_800)
        end = start.addingTimeInterval(6 * 3_600)
        if AppShellUITestConfiguration.usesAcceptanceData {
            let saved = AppShellUITestConfiguration.defaults.object(forKey: "Acceptance_Clock") as? Double
            now = saved.map { Date(timeIntervalSince1970: $0) } ?? AppShellUITestClubData.now
            return
        }
        switch AppShellUITestConfiguration.clubScenario {
        case "night-before", "night-completion-before": now = start.addingTimeInterval(-1)
        case "night-overnight": now = start.addingTimeInterval(3_600)
        default: now = start.addingTimeInterval(60)
        }
    }

    func makeModel() -> ClubHomeModel {
        ClubHomeModel(now: { self.now }, calendar: { self.calendar }, timeZone: { self.calendar.timeZone },
            sleep: { [self] _ in try await self.waitForCancellation() })
    }

    func events(from original: [MovieNightEvent]) -> [MovieNightEvent] {
        original.map { event in
            guard event.id == AppShellUITestClubData.nextNightID else { return event }
            var event = event
            event.proposedStart = start
            if AppShellUITestConfiguration.clubScenario == "night-proposed" { event.status = .open }
            return event
        }
    }

    /// Controlled replacement for the one-shot sleep. Each explicit clock change
    /// uses the existing model refresh entry point and cancels its previous wait.
    private func waitForCancellation() async throws {
        waitCount += 1
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                if Task.isCancelled { continuation.resume(throwing: CancellationError()) }
                else { waiters[id] = continuation }
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.waiters.removeValue(forKey: id)?.resume(throwing: CancellationError())
            }
        }
    }
}
#endif
