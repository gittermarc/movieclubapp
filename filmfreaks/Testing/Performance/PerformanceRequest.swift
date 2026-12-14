#if DEBUG
import Foundation

/// A command can only address the shell session selected by the existing runtime.
nonisolated struct PerformanceRequest {
    nonisolated enum Phase: String { case prepare, run, cleanup }
    nonisolated enum Failure: LocalizedError {
        case arguments, ownership, configuration, staleSelection, alreadyRun

        var errorDescription: String? {
            switch self {
            case .arguments: return "Ungültige oder widersprüchliche Startargumente."
            case .ownership: return "Die isolierte Sitzung fehlt, ist belegt oder gehört zu einer anderen Probe."
            case .configuration: return "Unerwartete Messphase."
            case .staleSelection: return "Die vorbereitete Gruppen- oder Profilwahl fehlt."
            case .alreadyRun: return "Diese Sitzung wurde bereits gemessen."
            }
        }
    }
    let phase: Phase
    let count: Int
    let disk: Bool
    let fails: Bool
    let sessionID: String

    @MainActor
    static func current() throws -> Self {
        let runtime = DataSafetyRuntime.currentSnapshot
        guard runtime.requiresIsolation, let fixture = runtime.uiFixture, fixture.kind == .appShell,
              let id = ProcessInfo.processInfo.environment["TMC_APP_SHELL_UI_SESSION_ID"],
              UUID(uuidString: id)?.uuidString.lowercased() == fixture.sessionID else {
            throw Failure.ownership
        }
        return try Self(arguments: ProcessInfo.processInfo.arguments, sessionID: fixture.sessionID,
                        sizes: PerformanceCollection.sizes)
    }

    init(arguments: [String], sessionID: String, sizes: [Int]) throws {
        func value(_ key: String) throws -> String {
            let hits = arguments.indices.filter { arguments[$0] == key }
            guard hits.count == 1, let index = hits.first, arguments.indices.contains(index + 1)
            else { throw Failure.arguments }
            return arguments[index + 1]
        }
        let cache = try value("-tmc-cache")
        let optional = try value("-tmc-optional")
        let incompatible = ["-shell-ui-", "-club-", "-planning-", "-abschluss-", "-rating-draft-"]
        guard arguments.contains("-app-shell-ui-test"),
              !arguments.contains(where: { argument in incompatible.contains { argument.hasPrefix($0) } }),
              let phase = Phase(rawValue: try value("-tmc-performance")),
              let count = Int(try value("-tmc-size")), sizes.contains(count),
              ["empty", "disk"].contains(cache), ["success", "failure"].contains(optional),
              UUID(uuidString: sessionID)?.uuidString.lowercased() == sessionID else {
            throw Failure.arguments
        }
        self.phase = phase
        self.sessionID = sessionID
        self.count = count
        disk = cache == "disk"
        fails = optional == "failure"
    }
}
#endif
