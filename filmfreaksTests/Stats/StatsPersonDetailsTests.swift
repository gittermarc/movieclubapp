import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct StatsPersonDetailsTests {
    @Test func latePersonCannotReplaceTheCurrentlySelectedPerson() async throws {
        let gate = StatsPersonFetchGate()
        let context = MovieRatingWriteContext(groupId: "A", activationID: UUID())
        let model = StatsPersonDetailsModel(fetchDetails: { id in try await gate.fetch(id) })
        defer { model.clear(); gate.cancelPending() }
        model.select(actor(1), context: context, contextIsCurrent: { true })
        try await waitForRequests(1, gate: gate)
        model.select(actor(2), context: context, contextIsCurrent: { true })
        try await waitForRequests(2, gate: gate)

        gate.finish(1, details: details(2))
        try await waitUntil { model.details?.id == 2 }
        gate.finish(0, details: details(1))
        for _ in 0..<20 { await Task.yield() }

        #expect(model.actor?.personId == 2)
        #expect(model.details?.id == 2)
        #expect(!model.isLoading)
    }

    @Test func delayedPersonChecksTheLiveActivationAndCannotReturnAfterABA() async throws {
        let gate = StatsPersonFetchGate()
        let firstA = MovieRatingWriteContext(groupId: "A", activationID: UUID())
        let b = MovieRatingWriteContext(groupId: "B", activationID: UUID())
        let nextA = MovieRatingWriteContext(groupId: "A", activationID: UUID())
        var currentContext = firstA
        let model = StatsPersonDetailsModel(fetchDetails: { id in try await gate.fetch(id) })
        defer { model.clear(); gate.cancelPending() }
        model.select(actor(1), context: firstA, contextIsCurrent: { currentContext == firstA })
        try await waitForRequests(1, gate: gate)
        currentContext = b
        model.clear()
        currentContext = nextA
        model.select(actor(1), context: nextA, contextIsCurrent: { currentContext == nextA })
        try await waitForRequests(2, gate: gate)

        gate.finish(1, details: details(1, name: "Current activation"))
        try await waitUntil { model.details?.name == "Current activation" }
        gate.finish(0, details: details(1, name: "Old activation"))
        for _ in 0..<20 { await Task.yield() }

        #expect(model.context == nextA)
        #expect(model.details?.name == "Current activation")
    }

    @Test func personResponseIsRejectedBeforeGroupChangeCallbackClearsTheSelection() async throws {
        let gate = StatsPersonFetchGate()
        let a = MovieRatingWriteContext(groupId: "A", activationID: UUID())
        let b = MovieRatingWriteContext(groupId: "B", activationID: UUID())
        var currentContext = a
        let model = StatsPersonDetailsModel(fetchDetails: { id in try await gate.fetch(id) })
        defer { model.clear(); gate.cancelPending() }
        model.select(actor(1), context: a, contextIsCurrent: { currentContext == a })
        try await waitForRequests(1, gate: gate)
        currentContext = b
        gate.finish(0, details: details(1))
        for _ in 0..<20 { await Task.yield() }
        #expect(model.details == nil)
        model.clear()
        #expect(model.actor == nil)
        #expect(!model.isLoading)
    }

    private func actor(_ id: Int) -> ActorEntry {
        ActorEntry(personId: id, name: "Person \(id)", count: 1)
    }

    private func details(_ id: Int, name: String = "Person") -> TMDbPersonDetails {
        TMDbPersonDetails(
            id: id, name: name, biography: nil, birthday: nil, deathday: nil,
            place_of_birth: nil, profile_path: nil, homepage: nil,
            known_for_department: nil, also_known_as: nil, popularity: nil
        )
    }

    private func waitForRequests(_ count: Int, gate: StatsPersonFetchGate) async throws {
        try await dataSafetyEventually("The person request did not reach its controlled response gate.") {
            gate.count >= count
        }
    }

    private func waitUntil(_ predicate: @MainActor () -> Bool) async throws {
        try await dataSafetyEventually("The current person response did not publish.", condition: predicate)
    }
}

@MainActor
private final class StatsPersonFetchGate {
    private var requests: [CheckedContinuation<TMDbPersonDetails, any Error>?] = []
    private var isClosed = false
    var count: Int { requests.count }

    func fetch(_ id: Int) async throws -> TMDbPersonDetails {
        guard !isClosed else { throw CancellationError() }
        // Ignore task cancellation while held so tests still deliver old results
        // after selection/activation changes; explicit fixture cleanup releases all.
        return try await withCheckedThrowingContinuation { continuation in
            requests.append(continuation)
        }
    }

    func finish(_ index: Int, details: TMDbPersonDetails) {
        guard requests.indices.contains(index), let request = requests[index] else { return }
        requests[index] = nil
        request.resume(returning: details)
    }

    func cancelPending() {
        isClosed = true
        let pending = requests.compactMap { $0 }
        requests = requests.map { _ in nil }
        for request in pending { request.resume(throwing: CancellationError()) }
    }
}
