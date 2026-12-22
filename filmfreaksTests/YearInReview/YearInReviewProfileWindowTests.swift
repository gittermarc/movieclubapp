#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewProfileWindowTests {
    private typealias Club = YearInReviewHistory

    @Test func sharedSelectionRetiresBothPersonalPagesWithoutSharingTheirYears() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let first = YearInReviewProfileProbe()
        let second = YearInReviewProfileProbe()
        let left = setup.owner(work: first.work())
        let right = setup.owner(work: second.work())
        defer { left.close(); right.close() }
        left.start()
        right.start()
        _ = try await left.finishedSnapshot()
        _ = try await right.finishedSnapshot()
        try await left.openPersonalYear()
        #expect(right.perspective == .club)
        #expect(second.personal.value == 0)
        let current = try await right.openPersonalYear()
        left.select(year: 2025, generation: left.generation)
        _ = try await left.finishedSnapshot()
        #expect(left.personal?.report.year == 2025)
        #expect(left.personal?.report.scoreSum == 26)
        #expect(right.personal == current)
        #expect(current.report.year == 2026)
        #expect(current.report.scoreSum == 23)

        for owner in [left, right] {
            owner.startStory(generation: owner.generation)
            let start = try #require(owner.storyPage)
            owner.sendStory(.jump(.memory), token: start.token)
        }
        let earlierQuestion = try #require(left.storyPage)
        let currentQuestion = try #require(right.storyPage)
        #expect(earlierQuestion.memory?.gapCount == 2 && currentQuestion.memory?.gapCount == 1)
        #expect(earlierQuestion.reel.films.first?.title == "Deich")
        #expect(currentQuestion.reel.films.first?.title == "Hafen")
        let reveal = YearInReviewStoryAction.answerMemory(nil, token: earlierQuestion.reel.token)
        right.sendStory(reveal, token: currentQuestion.token)
        left.sendStory(reveal, token: earlierQuestion.token)
        #expect(left.storyPage?.personal?.gaps.map(\.film.title) == ["Deich", "Strand"])
        #expect(right.storyPage == currentQuestion)

        let leftToken = left.generation
        let rightToken = right.generation
        setup.users.selectedUser = Club.c
        #expect(left.storyPage == nil && right.storyPage == nil)
        #expect(left.selectedPersonalScenes == nil && right.selectedPersonalScenes == nil)
        #expect(left.personal == nil)
        #expect(right.personal == nil)
        #expect(left.perspective == .club)
        #expect(right.perspective == .club)
        let leftClub = try await left.finishedSnapshot()
        let rightClub = try await right.finishedSnapshot()
        #expect(leftClub.report.year == 2025)
        #expect(rightClub.report.year == 2026)
        #expect(left.profile?.id == Club.c.id)
        #expect(right.profile?.id == Club.c.id)
        left.select(perspective: .personal, generation: leftToken)
        right.select(perspective: .personal, generation: rightToken)
        #expect(left.perspective == .club)
        #expect(right.perspective == .club)
        let earlier = try await left.openPersonalYear()
        #expect(earlier.report.filmCount == 0)
        #expect(earlier.report.average == nil)
        #expect(right.personal == nil)
        let later = try await right.openPersonalYear()
        #expect(later.report.filmCount == 3)
        #expect(later.report.scoreSum == 19)
        #expect(left.personal == earlier)
        #expect(first.shared.indexes.value == 1)
        #expect(second.shared.indexes.value == 1)
        #expect(first.shared.reports.value == 2)
        #expect(second.shared.reports.value == 1)
    }

    @Test func anUnpublishedReadFailureBlocksPersonalValuesAndProfileActions() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.b
        let probe = YearInReviewProfileProbe()
        let model = setup.owner(work: probe.work())
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let key = setup.movies.groupKey(setup.movies.currentGroupId)
        setup.movies.ratingRestoreErrors[key] = "Unlesbar"
        model.select(perspective: .personal, generation: model.generation)
        #expect(model.visiblePhase == .unavailable)
        #expect(model.profile == nil)
        #expect(model.perspective == .club)
        #expect(probe.personal.value == 0)
        setup.movies.ratingRestoreErrors.removeValue(forKey: key)
        try await model.openPersonalYear()
        setup.movies.cacheLoadErrors[key] = "Unlesbar"
        #expect(model.personal == nil)
        #expect(model.profile == nil)
        setup.movies.cacheLoadErrors.removeValue(forKey: key)
        setup.users.activeRefreshContext = nil
        #expect(model.personal == nil)
        #expect(model.profile == nil)
        #expect(model.visiblePhase == .unavailable)
        #expect(probe.personal.value == 1)
    }

    @Test func closingTheOwnerRejectsAPersonalResultThatIgnoredCancellation() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let model = setup.owner(work: YearInReviewProfileProbe().work(holding: gate))
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let menu = model.generation
        model.select(perspective: .personal, generation: menu)
        let held = try #require(model.task)
        try await dataSafetyEventually("The personal page must be in flight when the window closes.") {
            gate.isHolding
        }
        model.close()
        gate.release()
        await held.value
        model.select(perspective: .personal, generation: menu)
        #expect(model.profile == nil)
        #expect(model.personal == nil)
        #expect(model.visiblePhase == .unavailable)
    }
}
#endif
