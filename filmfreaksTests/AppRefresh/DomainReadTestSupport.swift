import Foundation
@testable import filmfreaks

nonisolated enum DomainReadTestError: Error { case offline }

@MainActor
final class MemberReadGate: MemberCloudReading {
    let entered = TestEventCounter()
    var requests: [String] = []
    var active = 0
    var maximumActive = 0
    var immediateMembers: [CloudKitUserStore.CloudMember]?
    private var pending: [CheckedContinuation<[CloudKitUserStore.CloudMember], any Error>?] = []

    func fetchMembers(forGroupId groupId: String) async throws -> [CloudKitUserStore.CloudMember] {
        requests.append(groupId)
        active += 1
        maximumActive = max(maximumActive, active)
        defer { active -= 1 }
        if let immediateMembers { return immediateMembers }
        return try await withCheckedThrowingContinuation { continuation in
            pending.append(continuation)
            entered.increment()
        }
    }

    func finish(_ result: Result<[CloudKitUserStore.CloudMember], any Error>, at index: Int = 0) {
        guard pending.indices.contains(index) else { return }
        let continuation = pending[index]
        pending[index] = nil
        continuation?.resume(with: result)
    }

    func releaseAll() {
        for index in pending.indices { finish(.failure(CancellationError()), at: index) }
    }
}

@MainActor
final class MovieNightReadGate: MovieNightCloudReading {
    let entered = TestEventCounter()
    var snapshotRequests: [String] = []
    var changesRequests: [String] = []
    var active = 0
    var maximumActive = 0
    var immediateSnapshot: CloudKitMovieNightStore.MovieNightSnapshot?
    private var pending: [CheckedContinuation<CloudKitMovieNightStore.MovieNightSnapshot, any Error>?] = []

    func fetchMovieNightChanges(forGroupId groupId: String) async throws -> CloudKitMovieNightStore.MovieNightChanges {
        changesRequests.append(groupId)
        return CloudKitMovieNightStore.MovieNightChanges(
            changedEvents: [], deletedEventIDs: [], changedResponses: [], deletedResponseIDs: [],
            changedActivity: [], deletedActivityIDs: [], changedPresets: [], deletedPresetIDs: [], isInitial: false
        )
    }

    func fetchMovieNightSnapshot(forGroupId groupId: String) async throws -> CloudKitMovieNightStore.MovieNightSnapshot {
        snapshotRequests.append(groupId)
        active += 1
        maximumActive = max(maximumActive, active)
        defer { active -= 1 }
        if let immediateSnapshot { return immediateSnapshot }
        return try await withCheckedThrowingContinuation { continuation in
            pending.append(continuation)
            entered.increment()
        }
    }

    func finish(_ result: Result<CloudKitMovieNightStore.MovieNightSnapshot, any Error>, at index: Int = 0) {
        guard pending.indices.contains(index) else { return }
        let continuation = pending[index]
        pending[index] = nil
        continuation?.resume(with: result)
    }

    func releaseAll() {
        for index in pending.indices { finish(.failure(CancellationError()), at: index) }
    }
}

func domainTestContext(_ groupId: String?) -> MovieRatingWriteContext {
    MovieRatingWriteContext(groupId: groupId, activationID: UUID())
}
