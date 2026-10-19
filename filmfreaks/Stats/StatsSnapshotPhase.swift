import Foundation

nonisolated enum StatsSnapshotPhase: String, Sendable {
    case calculating
    case available
    case empty
}
