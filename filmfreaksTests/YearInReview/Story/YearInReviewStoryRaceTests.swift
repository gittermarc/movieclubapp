#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewStoryRaceTests {
    private typealias Club = YearInReviewHistory

    @Test func aReactivatedGroupCannotUseItsPreviousBuildOrCardAction() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        setup.rig.fixture.persistence.flushPendingWritesForTesting()
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let model = setup.owner(work: YearInReviewBuildProbe().work(holdReport: gate, onlyForYear: 2025))
        defer { model.close() }
        model.start()
        let initial = try await model.finishedSnapshot()
        model.startStory(generation: model.generation)
        let first = try #require(model.storyPage)
        model.sendStory(.jump(.finale), token: first.token)
        let finale = try #require(model.storyPage)
        model.select(year: 2025, generation: model.generation)
        let pending = try #require(model.task)
        try await dataSafetyEventually("Die Jahreswahl muss noch ausstehen.") { gate.isHolding }
        model.startStory(generation: model.generation)
        #expect(model.storyPage == nil && model.visiblePhase == .loading)
        let movies = setup.movies
        movies.activateGroup(id: "review-b", name: nil, refresh: false)
        setup.users.activate(context: movies.ratingWriteContext)
        movies.activateGroup(id: initial.report.scope.context.groupId, name: nil, refresh: false)
        setup.users.activate(context: movies.ratingWriteContext)
        setup.users.selectedUser = Club.a
        let other = setup.owner()
        defer { other.close() }
        other.start()
        let renewed = try await other.finishedSnapshot()
        #expect(renewed.report.scope.context != initial.report.scope.context)
        other.startStory(generation: other.generation)
        let current = try #require(other.storyPage)
        gate.release()
        await pending.value
        await model.task?.value
        model.sendStory(.openCard, token: finale.token)
        other.sendStory(.openCard, token: finale.token)
        #expect(model.visiblePhase == .unavailable && model.storyPage == nil && model.cardID == nil)
        #expect(other.storyPage == current && other.cardID == nil)
    }

    @Test func aHeldPersonalResultCannotStartAfterLosingAndSelectingTheSameProfile() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let probe = YearInReviewProfileProbe()
        let model = setup.owner(work: probe.work(holding: gate))
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        model.startStory(generation: model.generation)
        let club = try #require(model.storyPage)
        model.sendStory(.changePerspective, token: club.token)
        let held = try #require(model.task)
        try await dataSafetyEventually("Die persönliche Berechnung muss noch ausstehen.") { gate.isHolding }
        let pending = model.generation
        model.startStory(generation: pending)
        model.sendStory(.next, token: club.token)
        #expect(model.storyPage == nil && model.personal == nil && model.perspective == .personal)
        setup.users.selectedUser = nil
        #expect(model.storyPage == nil && model.perspective == .club && held.isCancelled)
        setup.users.selectedUser = Club.a
        model.startStory(generation: pending)
        gate.release()
        await held.value
        #expect(model.storyPage == nil && model.personal == nil && model.perspective == .club)
        model.startStory(generation: model.generation)
        let fresh = try #require(model.storyPage)
        model.sendStory(.changePerspective, token: fresh.token)
        _ = try await model.finishedSnapshot()
        let mine = try #require(model.storyPage)
        #expect(mine.perspective == .personal && mine.filmCount == 4)
        setup.users.selectedUser = Club.b
        #expect(model.storyPage == nil && model.personal == nil)
        setup.users.selectedUser = Club.a
        model.sendStory(.next, token: mine.token)
        #expect(model.storyPage == nil && model.perspective == .club)
        #expect(probe.shared.indexes.value == 1 && probe.personal.value == 2)
    }

    @Test func aNewYearCanFinishWhileTheFirstPersonalYearIsStillSuspended() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let probe = YearInReviewProfileProbe()
        let model = setup.owner(work: probe.work(holding: gate))
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        model.startStory(generation: model.generation)
        let club = try #require(model.storyPage)
        model.sendStory(.changePerspective, token: club.token)
        let first = try #require(model.task)
        try await dataSafetyEventually("Die erste persönliche Berechnung muss noch ausstehen.") { gate.isHolding }
        let menu = model.generation
        model.select(year: 2025, generation: menu)
        #expect(first.isCancelled && model.storyPage == nil)
        _ = try await model.finishedSnapshot()
        let current = try #require(model.storyPage)
        #expect(current.year == 2025 && current.scene == .opening && current.perspective == .personal)
        #expect(current.highlightCount == 4)
        gate.release()
        await first.value
        model.select(year: 2026, generation: menu)
        #expect(model.storyPage == current)
        #expect(probe.personal.value == 2 && probe.shared.indexes.value == 1 && probe.shared.reports.value == 2)
    }
}
#endif
