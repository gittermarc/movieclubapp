import Foundation
import Testing
internal import SwiftUI
@testable import filmfreaks

@MainActor
struct StatsPresentationNavigationTests {
    @Test func shellTasteCommandsCarryFullActivationAndEachNewCommandReopensTheSection() throws {
        let shell = AppShellState()
        let context = StatsIncrementalTestSupport.context()
        shell.activate(context: context)
        var presentation = StatsPresentationState()
        #expect(shell.apply(.statistics(.tasteDynamics), context: context))
        let first = try #require(shell.statsScrollRequest)
        #expect(first.context == context)
        presentation.receive(first, in: context)
        presentation.setTasteAnchorMounted(true, in: context)
        presentation.didScroll(first, in: context)
        presentation.expandedSections.remove(.taste)
        presentation.setTasteAnchorMounted(false, in: context)
        #expect(shell.apply(.statistics(.tasteDynamics), context: context))
        let repeated = try #require(shell.statsScrollRequest)
        #expect(repeated.id != first.id && repeated.context == context)
        let repeatedWasAccepted = presentation.receive(repeated, in: context)
        #expect(repeatedWasAccepted)
        #expect(presentation.expandedSections.contains(.taste))
        #expect(shell.selectedTab == .stats && shell.statsPath.isEmpty)
    }

    @Test func delayedShellHandoffsAndMountedRequestsLoseAuthorityAcrossGroupABA() throws {
        let shell = AppShellState()
        let firstA = StatsIncrementalTestSupport.context("A")
        let returnedA = StatsIncrementalTestSupport.context("A")
        shell.activate(context: firstA)
        shell.request(.statistics(.tasteDynamics))
        let command = try #require(shell.pendingIntent)
        shell.apply(command.intent, context: command.context)
        let old = try #require(shell.statsScrollRequest)
        var presentation = StatsPresentationState()
        presentation.receive(old, in: firstA)
        shell.activate(context: StatsIncrementalTestSupport.context("B"))
        shell.activate(context: returnedA)
        #expect(shell.statsScrollRequest == nil && shell.pendingIntent == nil)
        #expect(!shell.apply(command.intent, context: command.context))
        let staleWasAccepted = presentation.receive(old, in: returnedA)
        #expect(!staleWasAccepted)
        #expect(presentation.scrollTarget(for: old, in: returnedA, localSnapshotIsReady: true) == nil)
        shell.apply(.statistics(.overview), context: returnedA)
        #expect(shell.statsScrollRequest?.context == returnedA)
    }

    @Test func sectionNavigationNeverRebuildsTheReadyLocalSnapshotOrWaitsForOptionalPeople() async throws {
        let source = StatsPopularityTestSource()
        defer { source.close() }
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let builds = TestEventCounter()
        let inputs = StatsIncrementalTestSupport.inputs(context: StatsIncrementalTestSupport.context())
        let model = StatsViewModel(debounceNanos: 0, snapshotBuilder: { input in
            builds.increment()
            await gate.wait()
            return StatsIncrementalTestSupport.build(input)
        }, popularityClient: source.client)
        model.update(inputs)
        try await dataSafetyEventually("The controlled base build must start.") { gate.isHolding }
        var presentation = StatsPresentationState()
        let request = AppStatisticsScrollRequest(target: .tasteDynamics, context: inputs.context)
        presentation.receive(request, in: inputs.context)
        presentation.setTasteAnchorMounted(true, in: inputs.context)
        #expect(presentation.expandedSections == [.taste])
        #expect(presentation.scrollTarget(for: request, in: inputs.context,
            localSnapshotIsReady: model.phase(for: inputs) != .calculating) == nil)
        gate.release()
        try await dataSafetyEventually("The local result must be ready with optional people still held.") {
            model.phase(for: inputs) == .available && source.calls.count == 1
        }
        #expect(source.calls[0].continuation != nil)
        #expect(presentation.scrollTarget(for: request, in: inputs.context,
            localSnapshotIsReady: model.phase(for: inputs) != .calculating) == .tasteDynamics)
        let original = model.snapshot(for: inputs)
        for _ in 0..<5 {
            presentation.expandedSections = Set(StatsPresentationSection.allCases)
            presentation.expandedSections = []
        }
        #expect(builds.value == 1 && source.calls.count == 1)
        #expect(model.snapshot(for: inputs).filteredMovies == original.filteredMovies)
        #expect(model.snapshot(for: inputs).overallAverageRating == original.overallAverageRating)
        #expect(model.snapshot(for: inputs).totalRatingsCount == original.totalRatingsCount)
        let task = try #require(model.updateTask)
        source.finish(0)
        await task.value
    }
}
