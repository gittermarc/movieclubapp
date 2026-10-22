import Foundation
@testable import filmfreaks

@MainActor
final class CompletionWorkflowControl {
    nonisolated enum Interruption: Error { case stopped }
    let instant = CompletionTestData.date.addingTimeInterval(7_200)
    var allowed = true
    var ticket = GroupDiscoveryTicket(requestID: UUID(), runtimeID: UUID(), contextRevision: UUID())
    var accessError: Error?
    var accessGate: SnapshotBuildTestGate?
    var stopAfter: MovieNightCompletionOutcome.Boundary?
    var holdAt: MovieNightCompletionOutcome.Boundary?
    var stepGate = SnapshotBuildTestGate()
    private(set) var reached: [MovieNightCompletionOutcome.Boundary] = []
    private(set) var authorizationReads = 0

    func currentAuthorization() -> GroupDiscoveryTicket? {
        authorizationReads += 1
        return allowed ? ticket : nil
    }

    func verify() async throws {
        if let accessError { throw accessError }
        await accessGate?.wait()
    }

    func step(_ boundary: MovieNightCompletionOutcome.Boundary) async throws {
        reached.append(boundary)
        if holdAt == boundary { await stepGate.wait() }
        if stopAfter == boundary {
            stopAfter = nil
            throw Interruption.stopped
        }
    }
}

@MainActor
final class CompletionWorkflowMovieTransport: MovieCloudBatchWriting {
    struct Batch {
        let saves: [(Movie, Bool)]
        let deletes: [UUID]
        let group: String?
    }
    var online = false
    var gate: SnapshotBuildTestGate?
    private(set) var batches: [Batch] = []

    func modifyBatch(saveItems: [(Movie, Bool)], deleteIDs: [UUID], groupIdForDeletes: String?) async throws {
        batches.append(.init(saves: saveItems, deletes: deleteIDs, group: groupIdForDeletes))
        let current = gate
        gate = nil
        await current?.wait()
    }
}
