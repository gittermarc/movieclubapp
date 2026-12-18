import Foundation
import Testing
@testable import filmfreaks

extension MovieSearchViewModelProgressRaceTests {
    nonisolated enum FeedbackReply: CaseIterable, Sendable {
        case revalidation, partial, fallback
    }

    @Test(arguments: FeedbackReply.allCases)
    func aHideDuringTransportAppliesToEveryLaterEvent(reply: FeedbackReply) async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        rig.movies.movies = MovieSearchPerspectiveExamples.sharedPlan
        let store = rig.makeStore()
        let profile = try await rig.loadedContext(store)
        let window = MovieSearchFeedbackWindow(rig, store)
        defer { window.close() }
        let call = try await window.open()
        let stale = try window.value(call, ids: [201, 202], stale: true)
        let fresh = try window.value(call, ids: [201, 203])
        let partial = try window.value(call, ids: [201, 204], partial: true)
        let hidden = await store.hide(movieID: 201, context: profile)
        try #require(hidden != nil)
        switch reply {
        case .revalidation:
            window.source.send(.cached(stale, revalidating: true), call: call)
            try await dataSafetyEventually("The stale row must already exclude the hidden ID.") {
                window.cards == [202] && window.row?.phase == .refreshing
            }
            try await window.finish(call, .loaded(fresh))
            #expect(window.row?.phase == .ready)
            #expect(window.cards == [203])
        case .partial:
            try await window.finish(call, .partial(partial, message: "Unvollständig"))
            #expect(window.row?.phase == .partial)
            #expect(window.row?.errorMessage == "Unvollständig")
            #expect(window.cards == [204])
        case .fallback:
            try await window.finish(call, .failed(MovieSearchFeedbackWindow.kind, message: "Offline", fallback: stale))
            #expect(window.row?.phase == .failed)
            #expect(window.row?.errorMessage == "Offline")
            #expect(window.cards == [202])
        }
        #expect(window.source.calls.count == 1)
        #expect(!window.probe.returned.values.contains { $0.contains(201) })
    }

    @Test func aHeldLocalRankingCannotReplaceANewerConfirmedFeedbackRevision() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        rig.movies.movies = MovieSearchPerspectiveExamples.sharedPlan
        let store = rig.makeStore()
        let profile = try await rig.loadedContext(store)
        let window = MovieSearchFeedbackWindow(rig, store)
        defer { window.close() }
        let gate = SnapshotBuildTestGate()
        window.probe.gates[0] = gate
        let call = try await window.open()
        let value = try window.value(call, ids: [201, 202])
        window.source.send(.loaded(value), call: call, finish: true)
        try await dataSafetyEventually("Hold the ranking for the old, empty feedback file.") { gate.isHolding }
        let oldTask = try #require(window.model.club.task)
        let hidden = await store.hide(movieID: 201, context: profile)
        try #require(hidden != nil)
        try await dataSafetyEventually("The updated projection must not wait for the old ranking.") {
            window.cards == [202]
        }
        let current = try #require(window.model.clubCards)
        gate.release()
        await oldTask.value
        #expect(window.probe.returned[0] == [201, 202])
        #expect(window.model.clubCards == current)
        #expect(window.cards == [202])
        #expect(window.source.calls.count == 1)
    }
}
