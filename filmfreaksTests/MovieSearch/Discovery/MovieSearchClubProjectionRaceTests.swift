import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchClubProjectionRaceTests {
    private typealias Fixture = MovieSearchClubRaceFixture
    private typealias Club = MovieTasteClubFixture
    private let kind = MovieDiscoveryShelfKind.personalizedRecommendations

    @Test func fiveIndependentRowsAndChangedMembershipCanOvertakeAHeldProjection() async throws {
        let window = try Fixture(allKinds: true)
        defer { window.cleanup() }
        let gate = SnapshotBuildTestGate()
        window.probe.gates[0] = gate
        window.load()
        try await dataSafetyEventually("All six subscriptions must start.") { window.source.calls.count == 6 }
        let club = try #require(window.source.calls.firstIndex { $0.kind == kind })
        try window.reply(club)
        try await dataSafetyEventually("Hold Jan's result before any publication.") { gate.isHolding }
        let first = try #require(window.model.club.task)
        for (index, call) in window.source.calls.enumerated() where call.kind != kind {
            let value = MovieDiscoveryProgressTestSupport.value(call.kind, id: 300 + index)
            window.source.send(.loaded(value), call: index, finish: true)
        }
        try await dataSafetyEventually("Ranking must not serialize the other five rows.") {
            window.model.discoveryRows.filter { $0.kind != kind && $0.phase == .ready }.count == 5
        }
        #expect(window.cards.isEmpty)
        window.users.users = [Club.generous]
        window.load()
        try await dataSafetyEventually("Mira's result must not await the old calculation.") {
            window.cards == [202, 201] && window.clubRow?.phase == .ready
        }
        let latest = try #require(window.clubRow?.value?.rankedRecommendations)
        #expect(latest.map(\.result.id) == [202, 201])
        #expect(latest.first?.testedSources.first?.origin.seedID == 12)
        #expect(latest.first?.testedMatches.first?.facts.map(\.feature) == [.genre(18)])
        #expect(window.probe.memberships == [[Club.strict.id], [Club.generous.id]])
        gate.release()
        try await dataSafetyEventually("Both loads and the cancelled projection must finish.") {
            window.completed.count == 2 && window.probe.returned[0] == [201, 202]
        }
        await first.value
        #expect(window.clubRow?.value?.rankedRecommendations == latest)
        #expect(window.cards == [202, 201])
        #expect(window.source.calls.count == 6)
        #expect(!window.model.isLoadingDiscovery)
    }

    @Test func queuedNeutralResponseUsesMembershipChangedBeforeTheViewObserver() async throws {
        let window = try Fixture()
        defer { window.cleanup() }
        window.load()
        try await dataSafetyEventually("Open the initial subscription.") { window.source.calls.count == 1 }
        // No actor turn between enqueueing the neutral result and replacing Jan.
        try window.reply(0)
        window.users.users = [Club.generous]
        window.load()
        try await dataSafetyEventually("The queued response must use the current membership.") {
            window.completed.count == 2 && window.cards == [202, 201]
        }
        #expect(window.probe.memberships == [[Club.generous.id]])
        #expect(window.source.calls.count == 1)

        window.users.users = [Club.strict]
        #expect(window.cards.isEmpty)
        #expect(window.clubRow?.value?.rankedRecommendations == nil)
        window.load()
        try await dataSafetyEventually("The same pool must be reranked for Jan.") {
            window.cards == [201, 202] && window.completed.count == 3
        }
        #expect(window.source.calls.count == 1)
        #expect(window.probe.memberships == [[Club.generous.id], [Club.strict.id]])
    }

    @Test func reactivatedGroupRejectsOldRankingAndItsDeferredCleanup() async throws {
        let window = try Fixture()
        defer { window.cleanup() }
        let old = window.movies.ratingWriteContext
        let gate = try await window.holdInitialResult()
        let first = try #require(window.model.club.task)

        for id in ["kino-sued", Club.group] {
            window.movies.activateGroup(id: id, name: nil, refresh: false)
            window.users.activate(context: window.movies.ratingWriteContext)
        }
        window.users.users = [Club.generous]
        #expect(window.movies.ratingWriteContext.groupId == old.groupId)
        #expect(window.movies.ratingWriteContext.activationID != old.activationID)
        #expect(window.cards.isEmpty)
        window.model.bindDiscovery(to: window.collection, defaults: window.resources.defaults)
        window.load()
        try await dataSafetyEventually("The new activation must request its own delivery.") {
            window.source.calls.count == 2 && window.clubRow?.phase == .loading
        }
        gate.release()
        try await dataSafetyEventually("The first A must finish while the new A is loading.") {
            window.completed.contains(0) && window.probe.returned[0] == [201, 202]
        }
        await first.value
        #expect(window.clubRow?.phase == .loading)
        #expect(window.clubRow?.value == nil)
        #expect(window.model.isLoadingDiscovery)
        try window.reply(1)
        try await dataSafetyEventually("Only the second A can supply visible cards.") {
            window.completed.contains(1) && window.cards == [202, 201]
        }
        #expect(!window.model.isLoadingDiscovery)
    }
}
