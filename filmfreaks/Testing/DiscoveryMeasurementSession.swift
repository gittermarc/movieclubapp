#if DEBUG && targetEnvironment(simulator)
import Combine
import Foundation

@MainActor
final class DiscoveryMeasurementSession: ObservableObject {
    @Published private(set) var phase = "starting"
    private(set) var run: DiscoveryMeasurementRun?
    private(set) var problem = ""
    private(set) var report = ""
    private var values: [String: Double] = [:]
    private var reusing = false

    func start() async {
        guard phase == "starting" else { return }
        phase = "preparing"
        do {
            let request = try DiscoveryMeasurementRequest()
            switch request.phase {
            case .prepare:
                try request.prepare()
                phase = "prepared"
            case .cleanup:
                try request.cleanup()
                phase = "cleaned"
            case .empty, .disk:
                let session = try DiscoveryMeasurementRun(request: request)
                try await session.ready()
                run = session
                phase = "ready"
            }
        } catch { fail(error) }
    }

    func open() {
        guard let run, phase == "ready" else { unexpected(); return }
        phase = "opening"
        Task {
            do {
                values = try await run.open(reusing: reusing)
                phase = "visible"
            } catch { fail(error) }
        }
    }

    /// The XCUI clock has stopped. Confirm that tapping the observed
    /// control reaches the current first result and its real action guard.
    func tapped(_ item: MovieSearchDiscoveryItem, in context: MovieSearchActionContext) {
        guard let run, phase == "visible", item.result.id == run.ids.first,
              run.model.acceptsCard(item, action: .detail, context: context),
              run.model.detailValidity(for: item, context: context)?() == true
        else { unexpected(); return }
        phase = "checking"
        Task {
            do {
                if reusing {
                    let local = try await run.localChanges()
                    values.merge(local) { _, latest in latest }
                }
                values["dataVersion"] = Double(PerformanceCollection.version)
                values["responseVersion"] = Double(run.pages.responseVersion)
                report = String(decoding: try JSONEncoder().encode(values), as: UTF8.self)
                phase = "complete"
            } catch { fail(error) }
        }
    }

    var permitsReturn: Bool { run?.request.phase == .disk && !reusing && phase == "complete" }

    func leave() {
        guard permitsReturn, let run else { unexpected(); return }
        run.model.setDiscoveryVisible(false)
        reusing = true
        report = ""
        phase = "ready"
    }

    func unexpected() { fail(DiscoveryMeasurementRun.Failure.action) }

    private func fail(_ error: Error) {
        report = ""
        problem = "Entdecken · \(phase) · \(String(describing: error)) · \(error.localizedDescription)"
        phase = "error"
    }
}
#endif
