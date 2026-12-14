import Foundation
import XCTest

enum ShellPerformanceMode: String {
    case quick, full

    static func selected() throws -> Self {
        #if DEBUG
        let value = ProcessInfo.processInfo.environment["TMC_PERFORMANCE_MODE"] ?? "quick"
        guard let mode = Self(rawValue: value) else {
            throw ShellMeasurementError("Unbekannter Messmodus. Erlaubt sind quick und full.")
        }
        return mode
        #else
        throw XCTSkip("Die isolierte Shell-Messung benötigt eine Debug-Konfiguration.")
        #endif
    }

    var repetitions: Int { self == .quick ? 3 : 5 }

    var matrix: [ShellPerformanceCase] {
        var result: [ShellPerformanceCase] = []
        let counts = self == .quick ? [100] : [100, 1_000, 5_000]
        let outcomes = self == .quick ? [false] : [false, true]
        // Interleave states and sizes across repetitions to limit order effects.
        for index in 0..<repetitions {
            for count in counts {
                for disk in [false, true] {
                    for failure in outcomes {
                        result.append(ShellPerformanceCase(mode: self, count: count, disk: disk,
                            failure: failure, iteration: index + 1))
                    }
                }
            }
        }
        return result
    }

    var scrollCase: ShellPerformanceCase {
        ShellPerformanceCase(mode: self, count: self == .quick ? 100 : 5_000,
                             disk: true, failure: false, iteration: 1)
    }
}

struct ShellPerformanceCase {
    let mode: ShellPerformanceMode
    let count: Int
    let disk: Bool
    let failure: Bool
    let iteration: Int
    let sessionID = UUID().uuidString.lowercased()
    var cache: String { disk ? "disk" : "empty" }

    func arguments(_ phase: String) -> [String] {
        ["-app-shell-ui-test", "-tmc-performance", phase, "-tmc-size", String(count),
         "-tmc-cache", cache, "-tmc-optional", failure ? "failure" : "success"]
    }
}

struct ShellMeasurementError: LocalizedError {
    let detail: String
    init(_ detail: String) { self.detail = detail }
    var errorDescription: String? { detail }
}
