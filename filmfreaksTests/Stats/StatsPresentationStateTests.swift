import Foundation
import Testing
@testable import filmfreaks

struct StatsPresentationStateTests {
    @Test func tasteRequestOpensItsSectionBeforeDataAndWaitsForTheMountedAnchor() {
        let context = makeContext("A")
        let request = AppStatisticsScrollRequest(target: .tasteDynamics, context: context)
        var state = StatsPresentationState()
        let requestWasAccepted = state.receive(request, in: context)
        #expect(requestWasAccepted)
        #expect(state.expandedSections == [.taste])
        #expect(state.scrollTarget(for: request, in: context, localSnapshotIsReady: false) == nil)
        #expect(state.scrollTarget(for: request, in: context, localSnapshotIsReady: true) == nil)
        state.setTasteAnchorMounted(true, in: context)
        #expect(state.scrollTarget(for: request, in: context, localSnapshotIsReady: false) == nil)
        #expect(state.scrollTarget(for: request, in: context, localSnapshotIsReady: true) == .tasteDynamics)
        state.didScroll(request, in: context)
        #expect(state.pendingScrollRequest == nil)
        let consumedWasAccepted = state.receive(request, in: context)
        #expect(!consumedWasAccepted)
    }

    @Test func repeatedNewCommandsReopenAClosedSectionWithoutReplayingTheConsumedCommand() {
        let context = makeContext("A")
        let first = AppStatisticsScrollRequest(target: .tasteDynamics, context: context)
        let second = AppStatisticsScrollRequest(target: .tasteDynamics, context: context)
        var state = StatsPresentationState()
        state.receive(first, in: context)
        state.setTasteAnchorMounted(true, in: context)
        state.didScroll(first, in: context)
        state.expandedSections.remove(.taste)
        state.setTasteAnchorMounted(false, in: context)
        let consumedWasAccepted = state.receive(first, in: context)
        #expect(!consumedWasAccepted)
        #expect(state.expandedSections.isEmpty)
        let nextWasAccepted = state.receive(second, in: context)
        #expect(nextWasAccepted)
        #expect(state.expandedSections == [.taste])
        #expect(state.scrollTarget(for: second, in: context, localSnapshotIsReady: true) == nil)
        state.setTasteAnchorMounted(true, in: context)
        #expect(state.scrollTarget(for: second, in: context, localSnapshotIsReady: true) == .tasteDynamics)
    }

    @Test func anOlderCompletionCannotConsumeTheNewerRequest() {
        let context = makeContext("A")
        let old = AppStatisticsScrollRequest(target: .tasteDynamics, context: context)
        let next = AppStatisticsScrollRequest(target: .overview, context: context)
        var state = StatsPresentationState()
        state.receive(old, in: context)
        state.receive(next, in: context)
        state.setTasteAnchorMounted(true, in: context)
        #expect(state.scrollTarget(for: old, in: context, localSnapshotIsReady: true) == nil)
        state.didScroll(old, in: context)
        #expect(state.pendingScrollRequest == next)
        #expect(state.lastAppliedScrollRequestID == nil)
        #expect(state.scrollTarget(for: next, in: context, localSnapshotIsReady: false) == .overview)
        state.didScroll(next, in: context)
        #expect(state.lastAppliedScrollRequestID == next.id)
    }

    @Test func activationGatesApplyBeforeObserversAndAcrossAnAReturn() {
        let firstA = makeContext("A")
        let b = makeContext("B")
        let returnedA = makeContext("A")
        let old = AppStatisticsScrollRequest(target: .tasteDynamics, context: firstA)
        var state = StatsPresentationState()
        state.receive(old, in: firstA)
        state.setTasteAnchorMounted(true, in: firstA)
        for current in [b, returnedA] {
            // Before contextDidChange, even a fully mounted old section is invalid.
            #expect(state.scrollTarget(for: old, in: current, localSnapshotIsReady: true) == nil)
            let staleWasAccepted = state.receive(old, in: current)
            #expect(!staleWasAccepted)
            state.didScroll(old, in: current)
            #expect(state.lastAppliedScrollRequestID == nil)
            state.contextDidChange(to: current)
            #expect(state.pendingScrollRequest == nil)
            #expect(state.tasteAnchorContext == nil)
        }
        let next = AppStatisticsScrollRequest(target: .tasteDynamics, context: returnedA)
        state.receive(next, in: returnedA)
        state.setTasteAnchorMounted(true, in: returnedA)
        state.setTasteAnchorMounted(false, in: firstA)
        #expect(state.tasteAnchorContext == returnedA)
        #expect(state.scrollTarget(for: next, in: returnedA, localSnapshotIsReady: true) == .tasteDynamics)
    }

    @Test func neutralDisclosureSurvivesContextCleanupAndSeparateWindowsStayIndependent() {
        var first = StatsPresentationState()
        let second = StatsPresentationState()
        first.expandedSections = [.filmYear, .members]
        first.contextDidChange(to: makeContext("B"))
        #expect(first.expandedSections == [.filmYear, .members])
        #expect(second.expandedSections.isEmpty)
    }

    @Test(arguments: [AppStatisticsDestination.overview, .timeline, .goals])
    func secondaryRoutesNeverOpenTasteAndOverviewCanScrollWhileTheLocalBuildWaits(_ target: AppStatisticsDestination) {
        let context = makeContext("A")
        let request = AppStatisticsScrollRequest(target: target, context: context)
        var state = StatsPresentationState()
        let requestWasAccepted = state.receive(request, in: context)
        #expect(requestWasAccepted == (target == .overview))
        #expect(state.expandedSections.isEmpty)
        #expect(state.scrollTarget(for: request, in: context, localSnapshotIsReady: false)
            == (target == .overview ? .overview : nil))
    }

    private func makeContext(_ group: String) -> MovieRatingWriteContext {
        MovieRatingWriteContext(groupId: group, activationID: UUID())
    }
}
