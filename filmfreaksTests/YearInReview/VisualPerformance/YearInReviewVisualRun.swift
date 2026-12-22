#if DEBUG && targetEnvironment(simulator) && TMC_FILMJAHR_VISUAL
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
final class YearInReviewVisualRun {
    let setup: YearInReviewModelSetup
    let window: YearInReviewHostingWindow
    let source: YearInReviewVisualSource
    let size: Int
    var retainedPreviews = 0
    var metrics: [String: Int]

    init(setup: YearInReviewModelSetup, window: YearInReviewHostingWindow,
         source: YearInReviewVisualSource, size: Int) {
        self.setup = setup
        self.window = window
        self.source = source
        self.size = size
        metrics = ["size": size]
    }

    /// The two measurements use different owners and the same isolated
    /// image store. Opening the second report cannot reuse a first report.
    func measure(warm: Bool) async throws {
        let before = await source.bytes.preparations
        let loads = await source.bytes.loads
        let reads = source.reads
        let transfers = source.transfers
        let hits = source.hits
        let stage = YearInReviewVisualStage()
        let opening = try await setup.openImages(source.client)
        defer { opening.close() }
        let model = try #require(opening.model)
        defer { model.posterBinding.visualPresentation = nil }
        model.startStory(generation: model.generation)
        let page = try #require(model.storyPage)
        try #require(page.scene == .opening && page.filmCount == size && page.year == 2030)
        try #require(page.reel.films.count == 5 && source.reads == reads)

        try await stage.mount(model, in: window)
        let scene = try #require(stage.sceneUS)
        if !warm {
            try #require(source.transfers == 0 && loads == 0 && before == 0)
            try await stage.requestMissing(on: page)
        }
        try await stage.requireDisplay(of: page, model: model)
        let motif = try #require(stage.motifUS)
        let prefix = warm ? "warm" : "cold"
        let preparations = await source.bytes.preparations - before
        let bytes = await source.bytes.loads - loads
        let expected = warm ? 0 : 5
        try #require(source.reads - reads == 5 && source.transfers - transfers == expected)
        try #require(preparations == expected && bytes == expected)
        try #require(scene > 0 && motif > 0 && (warm || motif >= scene))
        try #require(stage.width > 0 && stage.height > 0 && stage.cost > 0)
        metrics[prefix + "SceneUS"] = scene
        metrics[prefix + "MotifUS"] = motif
        metrics[prefix + "Reads"] = source.reads - reads
        metrics[prefix + "Transfers"] = source.transfers - transfers
        metrics[prefix + "Preparations"] = preparations
        if warm {
            try #require(source.hits - hits == 5)
            metrics["warmHits"] = source.hits - hits
        } else {
            try #require(source.hits == 0)
            metrics["bitmapW"] = stage.width
            metrics["bitmapH"] = stage.height
            metrics["bitmapBytes"] = stage.cost
            try await swipe(model, from: page, stage: stage)
        }

        let last = try #require(model.storyPage)
        model.sendStory(.close, token: last.token)
        try #require(model.storyPage == nil && model.imageWorkersForTesting.isEmpty)
        try await window.mountVisual(EmptyView())
        try await checkPreviews(model, timing: !warm)
        // Only the five authorized poster thumbnails may persist in the
        // warm cache. Large decoded cards have their own transient owners.
        let cached = await source.cachedBytes
        try #require(cached == stage.cost)
    }

    /// Use exactly the two actions emitted by a completed chapter swipe.
    private func swipe(_ model: YearInReviewModel, from page: YearInReviewStoryPage,
                       stage: YearInReviewVisualStage) async throws {
        let before = await source.bytes.preparations
        let reads = source.reads
        let transfers = source.transfers
        model.sendStory(.next, token: page.token)
        let calendar = try #require(model.storyPage)
        try #require(calendar.scene == .calendar && calendar.reel.films.count == 3)
        try await stage.requireDisplay(of: calendar, model: model)
        let midway = await source.bytes.preparations
        try #require(source.reads - reads == 3 && midway - before <= 3)
        model.sendStory(.previous, token: calendar.token)
        let back = try #require(model.storyPage)
        try #require(back.scene == .opening && back.reel.films == page.reel.films)
        try await stage.requireDisplay(of: back, model: model)
        let after = await source.bytes.preparations
        try #require(after == midway && source.transfers == transfers && source.reads - reads == 8)
        metrics["swipeReads"] = source.reads - reads
        metrics["swipeTransfers"] = source.transfers - transfers
        metrics["swipePreparations"] = after - before
        metrics["backPreparations"] = after - midway
    }
}
#endif
