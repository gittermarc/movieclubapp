import Foundation
import Testing

@MainActor
struct TestFileOperationGateTests {
    @Test func manySuspendedObserversAllowIndependentSwiftWorkToProgress() async throws {
        let event = TestEventCounter()
        let observers = (0..<64).map { _ in Task.detached { try await event.wait() } }
        defer {
            event.increment()
            for observer in observers { observer.cancel() }
        }
        try await dataSafetyEventually("Not all event observers registered") {
            event.pendingWaiterCount == observers.count
        }
        let unrelated = await Task.detached { 42 }.value
        #expect(unrelated == 42)
        event.increment()
        for observer in observers { try await observer.value }
        #expect(event.pendingWaiterCount == 0)
        // A late observer sees the retained event without a second signal.
        try await event.wait(timeout: 0)
    }

    @Test func cancellationRacingObserverRegistrationRemovesEveryWaiter() async throws {
        let event = TestEventCounter()
        for _ in 0..<64 {
            let observer = Task.detached { try await event.wait() }
            observer.cancel()
            do {
                try await observer.value
                Issue.record("A cancelled observer unexpectedly completed")
            } catch is CancellationError {
                // Cancellation may arrive before or after continuation installation.
            }
        }
        #expect(event.pendingWaiterCount == 0)
        event.increment()
        try await event.wait(timeout: 0)
    }

    @Test func observerTimeoutIsFiniteAndALateSignalDoesNotResumeItTwice() async throws {
        let event = TestEventCounter()
        do {
            try await event.wait(timeout: 0.02)
            Issue.record("An absent event unexpectedly completed")
        } catch let failure as TestEventCounter.Failure {
            #expect(failure == .timedOut(expected: 1, observed: 0))
        }
        #expect(event.pendingWaiterCount == 0)
        event.increment()
        try await event.wait(timeout: 0)
    }

    @Test func repeatedReleaseBeforeWorkerStartRemainsReleased() async throws {
        let gate = TestFileOperationGate()
        gate.release()
        gate.release()
        try await runOnFileQueue {
            defer { gate.completed.increment() }
            try gate.hold(timeout: 0)
        }
        try await gate.started.wait(timeout: 0)
        try await gate.completed.wait(timeout: 0)
        #expect(gate.started.value == 1)
        #expect(gate.completed.value == 1)
    }

    @Test func failedTestBodyReleasesAndDrainsTheDiskOperationBeforeReturning() async throws {
        let gate = TestFileOperationGate()
        let operation = Task {
            try await runOnFileQueue {
                defer { gate.completed.increment() }
                try gate.hold()
            }
        }
        do {
            try await gate.whileHeld(operation: operation) { throw ProbeFailure.assertion }
            Issue.record("The test body error was lost")
        } catch ProbeFailure.assertion {
            #expect(gate.completed.value == 1)
        }
        try await operation.value
    }

    @Test func missingReleaseHasADistinctBoundedWorkerFailure() async throws {
        let gate = TestFileOperationGate()
        do {
            try await runOnFileQueue {
                defer { gate.completed.increment() }
                try gate.hold(timeout: 0.02)
            }
            Issue.record("An unreleased worker unexpectedly completed")
        } catch TestFileOperationGate.Failure.releaseTimedOut {
            #expect(gate.completed.value == 1)
        }
        gate.release()
    }

    private nonisolated enum ProbeFailure: Error { case assertion }

    private nonisolated func runOnFileQueue(_ body: @escaping @Sendable () throws -> Void) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(with: Result { try body() })
            }
        }
    }
}
