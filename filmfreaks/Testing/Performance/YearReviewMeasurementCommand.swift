#if DEBUG && targetEnvironment(simulator)
import Foundation

/// Parsing alone grants no file access. Only the isolated shell can create a request.
nonisolated struct YearReviewMeasurementCommand {
    nonisolated enum Phase: String { case prepare, measure, cleanup }
    typealias Failure = PerformanceRequest.Failure

    let phase: Phase
    let count: Int
    let runID: String
    let session: String
    let simulatorID: String

    init(arguments: [String], session: String, simulatorID: String, sizes: [Int]) throws {
        func value(_ key: String) throws -> String {
            let hits = arguments.indices.filter { arguments[$0] == key }
            guard hits.count == 1, let index = hits.first, arguments.indices.contains(index + 1)
            else { throw Failure.arguments }
            return arguments[index + 1]
        }
        let flags = ["-tmc-year-review-measure", "-tmc-size", "-tmc-year-review-run",
                     "-tmc-year-review-simulator"]
        let otherFixtures = ["-shell-ui-", "-club-", "-planning-", "-abschluss-", "-rating-draft-"]
        guard arguments.filter({ $0 == "-app-shell-ui-test" }).count == 1,
              arguments.filter({ $0.hasPrefix("-tmc-") }).count == flags.count,
              !arguments.contains(where: { argument in otherFixtures.contains { argument.hasPrefix($0) } }),
              let phase = Phase(rawValue: try value(flags[0])),
              let count = Int(try value(flags[1])), sizes.contains(count),
              try value(flags[1]) == String(count),
              UUID(uuidString: session)?.uuidString.lowercased() == session,
              let run = UUID(uuidString: try value(flags[2])),
              run.uuidString == (try value(flags[2])),
              let device = UUID(uuidString: simulatorID),
              device.uuidString == (try value(flags[3])),
              let sessionID = UUID(uuidString: session),
              Set([sessionID, device, run]).count == 3 else { throw Failure.arguments }
        self.phase = phase
        self.count = count
        self.runID = run.uuidString
        self.session = session
        self.simulatorID = device.uuidString
    }

    /// The local claim includes the complete route and excludes the phase.
    /// No identifier in this receipt is part of the exported measurements.
    var receipt: Data {
        Data("year-review/v1/\(simulatorID)/\(runID)/\(session)/\(count)".utf8)
    }
}
#endif
