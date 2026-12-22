#if DEBUG && targetEnvironment(simulator) && TMC_FILMJAHR_VISUAL
internal import CoreGraphics
import Dispatch
import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension YearInReviewVisualRun {
    /// Each decoded large bitmap belongs to a single preview. The weak
    /// owner must disappear on leaving that card, even on a second opening.
    func checkPreviews(_ model: YearInReviewModel, timing: Bool) async throws {
        for geometry in [YearInReviewCardGeometry.card, .story] {
            model.openCard(generation: model.generation)
            let id = try #require(model.cardID)
            model.setCardGeometry(geometry, cardID: id)
            let editor = try #require(model.cardEditor)
            weak var held: YearInReviewPreview?
            do {
                let start = DispatchTime.now().uptimeNanoseconds
                let result = try await model.generateTestPreview(cardID: id)
                let duration = Int((DispatchTime.now().uptimeNanoseconds - start) / 1_000)
                try #require(duration > 0 && result.geometry == geometry && geometry.matches(result.image))
                try #require(!result.hasCover && !result.png.isEmpty)
                try #require(result.text == YearInReviewCardText.plainText(for: editor.content))
                if timing { metrics[geometry == .card ? "render45US" : "render916US"] = duration }
                held = result
            }
            try #require(held != nil)
            model.closeCard(cardID: id)
            try #require(model.cardID == nil && model.cardPreview.result == nil && model.previewTask == nil)
            if held != nil { retainedPreviews += 1 }
            try #require(held == nil)
        }
    }

    /// The two workers have an actual bitmap but cannot deliver it until
    /// after closing and reopening the same story. Both slots stay occupied.
    func checkLateDisplay(_ spec: YearInReviewImageSpec) async throws {
        let opening = try await setup.openImages(source.client)
        defer { opening.close() }
        let model = try #require(opening.model)
        let binding = model.posterBinding
        let hits = source.hits
        let reads = source.reads
        source.hold = true
        defer {
            source.hold = false
            source.gate.release()
        }
        model.startStory(generation: model.generation)
        let page = try #require(model.storyPage)
        let first = try #require(binding.bind(reel: page.reel, spec: spec))
        try await dataSafetyEventually("Zwei Bildantworten zurückhalten") {
            self.source.gate.pendingWaitCount == 2
        }
        let delayed = source.gate.pendingWaitCount
        try #require(source.hits - hits == delayed && source.reads - reads == delayed)
        model.sendStory(.close, token: page.token)
        try #require(model.storyPage == nil)
        model.startStory(generation: model.generation)
        let again = try #require(model.storyPage)
        let current = try #require(binding.bind(reel: again.reel, spec: spec))
        try #require(again.reel.token != page.reel.token && current.ticket != first.ticket)
        let early = binding.display(for: again.reel, mount: current, spec: spec, animate: false)
        try #require(early.bitmaps.isEmpty && model.imageWorkersForTesting.count == 2)
        source.hold = false
        source.gate.release()
        try await model.waitForImages()
        let old = binding.display(for: page.reel, mount: first, spec: spec, animate: false)
        let valid = binding.display(for: again.reel, mount: current, spec: spec, animate: false)
        try #require(source.gate.hasFinished && old.bitmaps.isEmpty && old.load == nil)
        try #require(source.reads - reads == delayed + 5 && valid.bitmaps.count == 5)
        metrics["delayed"] = delayed
        metrics["staleImages"] = old.bitmaps.count + early.bitmaps.count
    }

    /// Exercise a new empty cache with one inaccessible file and one real
    /// decode error. No retry may occur without a fresh, explicit action.
    func checkFaults(_ damaged: YearInReviewVisualSource, spec: YearInReviewImageSpec) async throws {
        let opening = try await setup.openImages(damaged.client)
        defer { opening.close() }
        let model = try #require(opening.model)
        let binding = model.posterBinding
        model.startStory(generation: model.generation)
        let page = try #require(model.storyPage)
        let mount = try #require(binding.bind(reel: page.reel, spec: spec))
        try await model.waitForImages()
        let empty = binding.display(for: page.reel, mount: mount, spec: spec, animate: false)
        try #require(empty.bitmaps.isEmpty && damaged.reads == 5 && damaged.transfers == 0)
        let tap = try #require(empty.load)
        tap()
        tap()
        try await model.waitForImages()
        let partial = binding.display(for: page.reel, mount: mount, spec: spec, animate: false)
        try #require(partial.bitmaps.count == 3 && partial.failed && !partial.loading && partial.load != nil)
        tap()
        let missing = await damaged.bytes.missing
        let corrupt = await damaged.bytes.corrupt
        let attempts = await damaged.bytes.loads
        try #require(missing == 1 && corrupt == 1 && damaged.transfers == 5 && attempts == 5)
        try #require(model.imageWorkersForTesting.isEmpty)
        metrics["missing"] = missing
        metrics["corrupt"] = corrupt
    }
}
#endif
