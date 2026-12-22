#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewProfileRaceTests {
    private typealias Club = YearInReviewHistory

    @Test func aSelectionDuringInitialIndexingUsesThatBuildAndTheLatestProfile() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let probe = YearInReviewBuildProbe()
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let model = setup.owner(work: probe.work(holdIndex: gate))
        defer { model.close() }
        model.start()
        try await dataSafetyEventually("Hold the shared index before the first publication.") { gate.isHolding }
        setup.users.selectedUser = Club.c
        #expect(model.personal == nil)
        gate.release()
        _ = try await model.finishedSnapshot()
        #expect(model.profile?.id == Club.c.id)
        let current = try await model.openPersonalYear()
        #expect(current.report.memberID == Club.c.id)
        #expect(current.report.filmCount == 3)
        #expect(current.report.numericCount == 2)
        #expect(probe.indexes.value == 1)
        #expect(probe.reports.value == 1)
    }

    @Test func aSameTurnProfileRoundTripRetiresTheResponseAndItsMenuActions() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let probe = YearInReviewProfileProbe()
        let model = setup.owner(work: probe.work(holding: gate))
        defer { model.close() }
        model.start()
        let initial = try await model.finishedSnapshot()
        let menu = model.generation
        model.select(perspective: .personal, generation: menu)
        let held = try #require(model.task)
        try await dataSafetyEventually("Suspend A's first personal answer.") { gate.isHolding }
        #expect(model.selectedPersonalScenes == nil && model.selectedClubScenes == nil)
        #expect(model.entryReel == nil && model.storyPage == nil && model.imageAccess == nil)
        model.startStory(generation: model.generation)
        #expect(model.story.scene == nil)
        let pending = model.generation
        let activation = setup.users.groupActivationID
        setup.users.selectedUser = Club.b
        let intermediate = model.generation
        #expect(model.personal == nil)
        #expect(model.perspective == .club)
        setup.users.selectedUser = Club.a
        #expect(setup.users.groupActivationID == activation)
        #expect(model.generation != pending)
        #expect(model.generation != intermediate)
        #expect(model.perspective == .club)
        #expect(model.personal == nil)
        try await dataSafetyEventually("A fresh club page must not wait for A's old answer.") {
            model.snapshot != nil && model.profile?.id == Club.a.id
        }
        model.select(perspective: .personal, generation: menu)
        model.select(year: 2025, generation: pending)
        #expect(model.perspective == .club)
        #expect(model.snapshot == initial)
        gate.release()
        await held.value
        #expect(model.personal == nil)
        #expect(model.selectedPersonalScenes == nil && model.storyPage == nil)
        #expect(model.perspective == .club)
        #expect(probe.personal.value == 1)
        let current = try await model.openPersonalYear()
        #expect(current.report.memberID == Club.a.id)
        #expect(probe.personal.value == 2)
        #expect(probe.shared.indexes.value == 1)
        #expect(probe.shared.reports.value == 1)
    }

    @Test(arguments: [false, true])
    func aTransientMissingOrDuplicateIDRevokesTheSelectionPermanently(duplicate: Bool) async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        try await model.openPersonalYear()
        let old = model.generation
        let ambiguous = Club.members + [User(id: Club.a.id, name: "Andere Kopie")]
        setup.users.users = duplicate ? ambiguous : [Club.b, Club.c]
        #expect(model.personal == nil)
        #expect(model.profile == nil)
        #expect(model.perspective == .club)
        setup.users.users = Club.members
        #expect(model.generation != old)
        _ = try await model.finishedSnapshot()
        #expect(model.profile?.id == Club.a.id)
        model.select(perspective: .personal, generation: old)
        #expect(model.personal == nil)
        #expect(model.perspective == .club)

        setup.users.users = duplicate ? ambiguous : [Club.b, Club.c]
        let club = try await model.finishedSnapshot()
        #expect(club.report.totals.filmCount == 5)
        #expect(model.profile == nil)
        model.select(perspective: .personal, generation: model.generation)
        #expect(model.perspective == .club)
        #expect(model.personal == nil)
    }

    @Test func aHeldPersonalResultCannotCrossAGroupRoundTrip() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        setup.rig.fixture.persistence.flushPendingWritesForTesting()
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let model = setup.owner(work: YearInReviewProfileProbe().work(holding: gate))
        defer { model.close() }
        model.start()
        let first = try await model.finishedSnapshot()
        model.select(perspective: .personal, generation: model.generation)
        let held = try #require(model.task)
        try await dataSafetyEventually("Suspend the first group’s personal answer.") { gate.isHolding }
        let movies = setup.movies
        movies.activateGroup(id: "review-b", name: nil, refresh: false)
        setup.users.activate(context: movies.ratingWriteContext)
        movies.activateGroup(id: first.report.scope.context.groupId, name: nil, refresh: false)
        setup.users.activate(context: movies.ratingWriteContext)
        setup.users.selectedUser = Club.a
        #expect(model.personal == nil)
        let next = setup.owner()
        defer { next.close() }
        next.start()
        _ = try await next.finishedSnapshot()
        let fresh = try await next.openPersonalYear()
        #expect(fresh.report.scope.context != first.report.scope.context)
        #expect(fresh.report.memberID == Club.a.id)
        #expect(fresh.report.filmCount == 4)
        #expect(fresh.report.scoreSum == 23)
        gate.release()
        await held.value
        await model.task?.value
        #expect(model.visiblePhase == .unavailable)
        #expect(model.personal == nil)
        #expect(next.personal == fresh)
    }
}
#endif
