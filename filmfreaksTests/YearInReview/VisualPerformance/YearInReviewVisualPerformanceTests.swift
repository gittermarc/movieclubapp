#if DEBUG && targetEnvironment(simulator) && TMC_FILMJAHR_VISUAL
internal import CoreGraphics
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

/// Compiled only for the explicit visual run. No static initializer, test
/// plan entry, fixture, or work on the ordinary Unit and Full paths.
@MainActor
@Suite(.serialized)
struct YearInReviewVisualPerformanceTests {
    @Test(arguments: [100, 1000, 5000])
    func measureLocalArtwork(size: Int) async throws {
        let setup = try YearInReviewModelSetup(history: false)
        defer { setup.rig.fixture.cleanup() }
        try #require(setup.movies.cloudStore == nil && setup.movies.cloudRatingStore == nil)
        try #require(!setup.movies.automaticallyStartCloudSync && !setup.users.useCloud)
        let group = try #require(setup.movies.currentGroupId)
        let fixture = try await YearInReviewVisualFixture.make(size: size, group: group)
        setup.now = YearInReviewVisualFixture.now
        setup.users.users = [YearInReviewHistory.a]
        setup.users.selectedUser = YearInReviewHistory.a
        // Match a local publication, keeping fixture generation and disk
        // persistence outside the measured path.
        let prior = setup.movies.isApplyingCloudUpdate
        setup.movies.isApplyingCloudUpdate = true
        setup.movies.movies = fixture.movies
        setup.movies.isApplyingCloudUpdate = prior
        let revision = setup.movies.libraryRevision
        try #require(setup.movies.movies.count == size && fixture.posters.count == 5)
        let source = YearInReviewVisualSource(posters: fixture.posters)
        let faults = YearInReviewVisualSource(posters: fixture.posters, faults: true)
        defer {
            source.dispose()
            faults.dispose()
        }
        let window = try YearInReviewHostingWindow(width: 402)
        defer { window.close() }
        try await window.mountVisual(EmptyView())
        let run = YearInReviewVisualRun(setup: setup, window: window, source: source, size: size)
        try await run.measure(warm: false)
        try await run.measure(warm: true)
        let spec = try #require(YearInReviewImageSpec(
            kind: .poster, pointSize: CGSize(width: 108, height: 162), displayScale: 2
        ))
        try await run.checkLateDisplay(spec)
        try await run.checkFaults(faults, spec: spec)
        try #require(setup.movies.libraryRevision == revision && source.transfers == 5)
        try #require(!DataSafetyRuntime.allowsLiveServices && DataSafetyRuntime.requiresIsolation)
        let peak = max(source.peak, faults.peak)
        let live = source.liveRequests + faults.liveRequests + setup.rig.fixture.loader.requestedGroups.count
            + setup.rig.fixture.cloud.sent.count
        try #require(peak == 2 && live == 0 && run.retainedPreviews == 0)
        run.metrics["peak"] = peak
        run.metrics["liveRequests"] = live
        run.metrics["retainedPreviews"] = run.retainedPreviews
        let bytes = try JSONSerialization.data(withJSONObject: run.metrics, options: [.sortedKeys])
        print("TMC_FILMJAHR_VISUAL_V1 " + String(decoding: bytes, as: UTF8.self))
    }
}
#endif
