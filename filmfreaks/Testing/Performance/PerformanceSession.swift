#if DEBUG
import Foundation
import Combine
internal import SwiftUI

/// The two maintenance processes never mount a shell or open a measured store.
@MainActor
final class PerformanceSession: ObservableObject {
    @Published private(set) var phase = "starting"
    private(set) var problem = ""
    private(set) var run: PerformanceRun?
    private var command: PerformanceRequest?

    init() {
        do {
            let request = try PerformanceRequest.current()
            if request.phase == .run {
                let owner = try PerformanceOwnership(root: AppShellUITestConfiguration.rootURL, request: request)
                try owner.verify()
                let runtime = DataSafetyRuntime.currentSnapshot
                guard let suite = runtime.defaultsSuiteName, suite == runtime.uiFixture?.suiteName else {
                    throw PerformanceRequest.Failure.ownership
                }
                // Check the previous process's domain before constructing a
                // PersistenceManager, claiming the run or starting app clocks.
                try PerformanceDefaultsCheck(sessionID: request.sessionID)
                    .verify(defaults: AppShellUITestConfiguration.defaults, suite: suite)
                try owner.startOnce()
                run = try PerformanceRun(request: request)
            } else {
                command = request
            }
        } catch { fail(error) }
    }

    func maintain() async {
        guard let command else { return }
        self.command = nil
        do {
            let root = AppShellUITestConfiguration.rootURL
            let owner = try PerformanceOwnership(root: root, request: command)
            switch command.phase {
            case .prepare:
                guard let suite = DataSafetyRuntime.currentSnapshot.defaultsSuiteName,
                      AppShellUITestConfiguration.defaults.persistentDomain(forName: suite)?.isEmpty != false
                else { throw PerformanceRequest.Failure.ownership }
                try owner.create()
                let resources = DataSafetyResources(appShellSessionID: command.sessionID)
                let groupID = AppShellUITestFixture.groupA
                try PerformanceCollection.prepare(count: command.count, groupID: groupID, resources: resources)
                try PerformanceDefaultsCheck(sessionID: command.sessionID).prepare(resources: resources)
                try await PerformanceCaches(root: root).prepare(disk: command.disk)
                try owner.verify()
                phase = "prepared"
            case .cleanup:
                try owner.verify()
                let resources = DataSafetyResources(appShellSessionID: command.sessionID)
                try owner.verify()
                try resources.dispose()
                phase = "cleaned"
            case .run:
                throw PerformanceRequest.Failure.configuration
            }
        } catch { fail(error) }
    }

    private func fail(_ error: Error) {
        problem = "Messsitzung: \(String(describing: type(of: error))) · \(error.localizedDescription)"
        phase = "error"
    }
}

struct PerformanceSessionRoot: View {
    @StateObject private var session = PerformanceSession()

    var body: some View {
        if let run = session.run {
            AppShellUITestContent(performance: run)
        } else {
            VStack {
                Text(session.phase).accessibilityIdentifier("perf.phase")
                if !session.problem.isEmpty {
                    Text(session.problem).accessibilityIdentifier("perf.error")
                }
            }
            .task { await session.maintain() }
        }
    }
}
#endif
