#if DEBUG && targetEnvironment(simulator)
import Combine
import Foundation

@MainActor
final class YearReviewMeasurementSession: ObservableObject {
    typealias Run = YearReviewMeasurementRun
    private struct Receipt: Encodable {
        let sessionID: String
        let runID: String
        let count: Int
        let dataVersion: Int
        let isolated: Bool
        let metrics: [String: Double]
    }

    private let origin = Run.Meter.now()
    private var position = 0
    @Published private(set) var phase = "starting"
    private(set) var run: Run?
    private(set) var problem = ""
    private(set) var report = ""
    var mounted: Bool { position > 0 && problem.isEmpty }

    var next: String? {
        guard let run, phase != "busy", phase != "complete", problem.isEmpty else { return nil }
        return position < run.route.count ? run.route[position].rawValue : "finish"
    }

    func start() {
        guard phase == "starting" else { return }
        do {
            let request = try YearReviewMeasurementRequest()
            switch request.phase {
            case .prepare:
                let start = Run.Meter.now()
                try request.prepare()
                try publish(request, values: ["prepareMS": Run.Meter.elapsed(start)])
                phase = "prepared"
            case .measure:
                let session = try Run(request)
                session.metrics["startupMS"] = Run.Meter.elapsed(origin)
                run = session
                phase = "ready"
            case .cleanup:
                try request.cleanup()
                phase = "cleaned"
            }
        } catch { fail(error) }
    }

    func advance(_ action: String) {
        guard let run, next == action else { fail(Run.Failure.selection); return }
        phase = "busy"
        Task { @MainActor in
            do {
                if action == "finish" {
                    try publish(run.request, values: run.finish())
                    phase = "complete"
                } else {
                    let step = run.route[position]
                    try await run.perform(step)
                    position += 1
                    phase = step.rawValue
                }
            } catch { fail(error) }
        }
    }

    private func publish(_ request: YearReviewMeasurementRequest, values: [String: Double]) throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        let isolated = runtime.requiresIsolation && !runtime.allowsLiveServices
        guard isolated, runtime.uiFixture?.sessionID == request.session,
              runtime.defaultsSuiteName == request.suite, values.values.allSatisfy(\.isFinite)
        else { throw Run.Failure.receipt }
        let receipt = Receipt(sessionID: request.session, runID: request.runID, count: request.count,
                              dataVersion: PerformanceCollection.version, isolated: isolated, metrics: values)
        report = String(decoding: try JSONEncoder().encode(receipt), as: UTF8.self)
    }

    private func fail(_ error: Error) {
        problem = (error as? Run.Failure)?.rawValue ?? "setup"
        report = ""
        phase = "error"
    }
}
#endif
