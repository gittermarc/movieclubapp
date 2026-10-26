import Foundation
import Testing
@testable import filmfreaks

@MainActor
final class GoalsContextCloud: GoalsCloudSyncing {
    var holdYearly = false
    var holdCustom = false
    var holdSaves = false
    var yearly: [Int: Int] = [:]
    var custom = ViewingCustomGoalsPayload()
    var yearlyRequests: [String?] = []
    var customRequests: [String?] = []
    var saves: [(payload: ViewingCustomGoalsPayload, groupId: String?)] = []
    private var yearlyContinuations: [CheckedContinuation<[Int: Int], Never>?] = []
    private var customContinuations: [CheckedContinuation<ViewingCustomGoalsPayload, Never>?] = []
    private var saveContinuations: [CheckedContinuation<Void, Never>?] = []

    func fetchGoals(forGroupId groupId: String?) async throws -> [Int: Int] {
        yearlyRequests.append(groupId)
        guard holdYearly else { return yearly }
        return await withCheckedContinuation { yearlyContinuations.append($0) }
    }

    func fetchCustomGoals(forGroupId groupId: String?) async throws -> ViewingCustomGoalsPayload {
        customRequests.append(groupId)
        guard holdCustom else { return custom }
        return await withCheckedContinuation { customContinuations.append($0) }
    }

    func saveGoal(year: Int, target: Int, groupId: String?) async throws {}

    func saveCustomGoals(_ payload: ViewingCustomGoalsPayload, groupId: String?) async throws {
        saves.append((payload, groupId))
        guard holdSaves else { return }
        await withCheckedContinuation { saveContinuations.append($0) }
    }

    func finishYearly(_ result: [Int: Int], at index: Int = 0) {
        let continuation = yearlyContinuations[index]
        yearlyContinuations[index] = nil
        continuation?.resume(returning: result)
    }

    func finishCustom(_ result: ViewingCustomGoalsPayload, at index: Int = 0) {
        let continuation = customContinuations[index]
        customContinuations[index] = nil
        continuation?.resume(returning: result)
    }

    func finishSave(at index: Int) {
        let continuation = saveContinuations[index]
        saveContinuations[index] = nil
        continuation?.resume()
    }

    func releaseAll() {
        for continuation in yearlyContinuations { continuation?.resume(returning: [:]) }
        for continuation in customContinuations { continuation?.resume(returning: ViewingCustomGoalsPayload()) }
        for continuation in saveContinuations { continuation?.resume() }
        yearlyContinuations = []
        customContinuations = []
        saveContinuations = []
    }
}

@MainActor
func waitForGoals(_ predicate: () -> Bool) async throws {
    for _ in 0..<500 {
        if predicate() { return }
        try await Task.sleep(nanoseconds: 1_000_000)
    }
    Issue.record("The isolated goals request did not reach its suspension point.")
    throw GoalsContextTestTimeout.wait
}

enum GoalsContextTestTimeout: Error { case wait }

func goalsTestContext(_ groupId: String) -> MovieRatingWriteContext {
    MovieRatingWriteContext(groupId: groupId, activationID: UUID())
}

func goalsTestGoal(_ decade: Int) -> ViewingCustomGoal {
    ViewingCustomGoal(type: .decade, rule: .releaseDecade(decade), target: 5, startYear: 2026, durationYears: 1)
}
