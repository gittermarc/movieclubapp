import Foundation
import Testing

private enum DataSafetyTestWaitError: Error { case timedOut }

/// A suspended producer must fail diagnostically if it never reaches its gate.
/// A monotonic deadline and short asynchronous sleeps also work when the full
/// parallel test suite needs more than a fixed number of executor turns.
@MainActor
func dataSafetyEventually(
    _ message: String,
    timeout: Duration = .seconds(10),
    condition: @MainActor () -> Bool
) async throws {
    let clock = ContinuousClock()
    let deadline = clock.now.advanced(by: timeout)
    while !condition() {
        try Task.checkCancellation()
        guard clock.now < deadline else {
            Issue.record("\(message)")
            throw DataSafetyTestWaitError.timedOut
        }
        try await Task.sleep(nanoseconds: 10_000_000)
    }
    try Task.checkCancellation()
}
