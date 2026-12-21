#if DEBUG && targetEnvironment(simulator)
import Combine
import Foundation

/// One fixture owns only a scenario, a status and two counters. Each presentation
/// owns its provider and releases it independently of the lifetime of the fixture.
@MainActor
final class AppShellUITestExportReceiver: ObservableObject {
    let scenario: AppShellUITestExportScenario
    @Published private(set) var receipt = "idle 0 0"
    private var attempts = 0
    private var verified = 0

    static func makeIfRequested() -> AppShellUITestExportReceiver? {
        guard let scenario = AppShellUITestExportScenario.active else { return nil }
        return AppShellUITestExportReceiver(scenario: scenario)
    }

    private init(scenario: AppShellUITestExportScenario) {
        self.scenario = scenario
    }

    var isAllowed: Bool {
        DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices
            && AppShellUITestExportScenario.active == scenario
    }

    var presenter: CollectionExportSharePresenter {
        var result = CollectionExportSharePresenter { [weak self] item, events, _ in
            guard let self, self.isAllowed, events.mayPresent() else { return nil }
            return CollectionExportLocalReceiver(item: item, events: events, receiver: self)
        }
        result.localSave = { [weak self] item, events, _ in
            guard let self, self.isAllowed, events.mayPresent() else { return nil }
            return CollectionExportLocalReceiver(item: item, events: events, receiver: self, saving: true)
        }
        return result
    }

    func begin() -> Int {
        attempts += 1
        receipt = "checking \(attempts) \(verified)"
        return attempts
    }

    func finish(attempt: Int, matches: Bool) -> CollectionExportShareOutcome {
        guard attempt == attempts else { return .failed }
        guard matches && isAllowed else {
            receipt = "mismatch \(attempts) \(verified)"
            return .failed
        }
        verified += 1
        // Simulate cancellation only after a real byte-for-byte match.
        if attempt == 1, scenario == .retry || scenario == .restrictCSV {
            receipt = "cancelled \(attempts) \(verified)"
            return .cancelled
        }
        if scenario == .retry, attempt == 2 {
            receipt = "failed \(attempts) \(verified)"
            return .failed
        }
        receipt = "verified \(attempts) \(verified)"
        return .finished
    }
}
#endif
