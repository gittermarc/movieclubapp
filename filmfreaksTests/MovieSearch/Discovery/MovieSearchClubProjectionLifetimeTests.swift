import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchClubProjectionLifetimeTests {
    private typealias Fixture = MovieSearchClubRaceFixture
    private let kind = MovieDiscoveryShelfKind.personalizedRecommendations

    nonisolated enum Interruption: CaseIterable, Sendable {
        case query, focus, scene, titleSearch, suspend, cancel
    }

    @Test(arguments: Interruption.allCases)
    func interruptedRankingCannotPublishEvenIfTheWorkerIgnoresCancellation(_ reason: Interruption) async throws {
        let window = try Fixture()
        defer { window.cleanup() }
        let gate = try await window.holdInitialResult()
        let task = try #require(window.model.club.task)
        switch reason {
        case .query: window.model.query = "Neue Suche"
        case .focus: window.model.discoveryVisibilityProvider = { false }
        case .scene: window.model.discoverySceneIsActive = false
        case .titleSearch: window.model.isLoading = true
        case .suspend: window.model.suspend()
        case .cancel:
            window.cancelLoad()
            try await dataSafetyEventually("Cancellation must retire the projection while it is held.") {
                task.isCancelled
            }
        }
        gate.release()
        try await dataSafetyEventually("A non-cooperative worker still delivers a real ranking.") {
            window.probe.returned[0] == [201, 202] && window.completed.contains(0)
        }
        await task.value
        #expect(window.model.discoveryStates[kind]?.value == nil)
        #expect(window.model.discoveryStates[kind]?.isBusy != true)
        #expect(window.cards.isEmpty)
    }

    @Test func passingTheUsableDeadlineDuringRankingCannotExtendEitherLifetime() async throws {
        let window = try Fixture()
        defer { window.cleanup() }
        let gate = try await window.holdInitialResult(usableFor: 1)
        let task = try #require(window.model.club.task)
        window.probe.now = window.probe.now.addingTimeInterval(2)
        gate.release()
        try await dataSafetyEventually("The late ranking must finish without waiting for another response.") {
            window.probe.returned[0] == [201, 202] && window.completed.contains(0)
        }
        await task.value
        #expect(window.clubRow?.value == nil)
        #expect(!window.model.isLoadingDiscovery)
        #expect(window.source.calls.count == 1)
    }

    @Test func returningToATabReusesItsFreshPoolWithTheLatestMembersAndScrollAnchors() async throws {
        let window = try Fixture()
        defer { window.cleanup() }
        window.load()
        try await dataSafetyEventually("Open the club row.") { window.source.calls.count == 1 }
        try window.reply(0)
        try await dataSafetyEventually("Publish Jan's ordering.") {
            window.cards == [201, 202] && window.completed.contains(0)
        }
        let deadline = try #require(window.clubRow?.value?.usableUntil)
        window.model.discoveryScrollPositionID = kind.rawValue
        window.model.shelfScrollPositionIDs[kind.rawValue] = 201
        window.model.suspend()
        window.users.users = [MovieTasteClubFixture.generous]
        #expect(window.cards.isEmpty)
        window.model.resume()
        window.load()
        try await dataSafetyEventually("Resume from the neutral response without a second subscription.") {
            window.cards == [202, 201] && window.completed.contains(1)
        }
        #expect(window.source.calls.count == 1)
        #expect(window.clubRow?.value?.usableUntil == deadline)
        #expect(window.model.discoveryScrollPositionID == kind.rawValue)
        #expect(window.model.shelfScrollPositionIDs[kind.rawValue] == 201)
    }
}
