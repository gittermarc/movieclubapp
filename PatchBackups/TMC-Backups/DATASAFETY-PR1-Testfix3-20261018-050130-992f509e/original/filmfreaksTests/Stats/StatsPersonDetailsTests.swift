import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct StatsPersonDetailsTests {
    @Test func latePersonCannotReplaceTheCurrentlySelectedPerson() async {
        let gate = StatsPersonFetchGate()
        let context = MovieRatingWriteContext(groupId: "A", activationID: UUID())
        let model = StatsPersonDetailsModel(fetchDetails: { id in await gate.fetch(id) })
        model.select(actor(1), context: context, contextIsCurrent: { true })
        await waitForRequests(1, gate: gate)
        model.select(actor(2), context: context, contextIsCurrent: { true })
        await waitForRequests(2, gate: gate)

        await gate.finish(1, details: details(2))
        await waitUntil { model.details?.id == 2 }
        await gate.finish(0, details: details(1))
        for _ in 0..<20 { await Task.yield() }

        #expect(model.actor?.personId == 2)
        #expect(model.details?.id == 2)
        #expect(!model.isLoading)
    }

    @Test func delayedPersonChecksTheLiveActivationAndCannotReturnAfterABA() async {
        let gate = StatsPersonFetchGate()
        let firstA = MovieRatingWriteContext(groupId: "A", activationID: UUID())
        let b = MovieRatingWriteContext(groupId: "B", activationID: UUID())
        let nextA = MovieRatingWriteContext(groupId: "A", activationID: UUID())
        var currentContext = firstA
        let model = StatsPersonDetailsModel(fetchDetails: { id in await gate.fetch(id) })
        model.select(actor(1), context: firstA, contextIsCurrent: { currentContext == firstA })
        await waitForRequests(1, gate: gate)
        currentContext = b
        model.clear()
        currentContext = nextA
        model.select(actor(1), context: nextA, contextIsCurrent: { currentContext == nextA })
        await waitForRequests(2, gate: gate)

        await gate.finish(1, details: details(1, name: "Current activation"))
        await waitUntil { model.details?.name == "Current activation" }
        await gate.finish(0, details: details(1, name: "Old activation"))
        for _ in 0..<20 { await Task.yield() }

        #expect(model.context == nextA)
        #expect(model.details?.name == "Current activation")
    }

    @Test func personResponseIsRejectedBeforeGroupChangeCallbackClearsTheSelection() async {
        let gate = StatsPersonFetchGate()
        let a = MovieRatingWriteContext(groupId: "A", activationID: UUID())
        let b = MovieRatingWriteContext(groupId: "B", activationID: UUID())
        var currentContext = a
        let model = StatsPersonDetailsModel(fetchDetails: { id in await gate.fetch(id) })
        model.select(actor(1), context: a, contextIsCurrent: { currentContext == a })
        await waitForRequests(1, gate: gate)
        currentContext = b
        await gate.finish(0, details: details(1))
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

    private func waitForRequests(_ count: Int, gate: StatsPersonFetchGate) async {
        for _ in 0..<200 {
            if await gate.count >= count { return }
            try? await Task.sleep(nanoseconds: 5_000_000)
        }
        let actualCount = await gate.count
        #expect(actualCount >= count)
    }

    private func waitUntil(_ predicate: () -> Bool) async {
        for _ in 0..<200 {
            if predicate() { return }
            try? await Task.sleep(nanoseconds: 5_000_000)
        }
        #expect(predicate())
    }
}

private actor StatsPersonFetchGate {
    private var requests: [CheckedContinuation<TMDbPersonDetails, Never>?] = []
    var count: Int { requests.count }

    func fetch(_ id: Int) async -> TMDbPersonDetails {
        await withCheckedContinuation { continuation in
            requests.append(continuation)
        }
    }

    func finish(_ index: Int, details: TMDbPersonDetails) {
        guard requests.indices.contains(index), let request = requests[index] else { return }
        requests[index] = nil
        request.resume(returning: details)
    }
}
