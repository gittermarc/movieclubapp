#if DEBUG && targetEnvironment(simulator) && TMC_FILMJAHR_VISUAL
internal import CoreGraphics
import Dispatch
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
private struct FilmYearMeasuredStory: View {
    @ObservedObject var model: YearInReviewModel

    var body: some View {
        if let page = model.storyPage {
            YearInReviewStoryView(page: page) { action in
                guard model.story.reelID == page.reel.token else { return }
                model.sendStory(action, token: page.token)
            }
            .environment(\.yearInReviewPosterModel, model)
        }
    }
}

/// Read only small, anonymous observations. No callback holds an image or
/// publishes into SwiftUI. The clock stops at layout and at display handoff,
/// not at the later instant when the test notices a completed condition.
@MainActor
final class YearInReviewVisualStage {
    private let start = DispatchTime.now().uptimeNanoseconds
    private let frames = YearInReviewHostingFrames()
    private var current: UUID?
    private var load: (@MainActor () -> Void)?
    private var visible = 0
    private(set) var sceneUS: Int?
    private(set) var motifUS: Int?
    private(set) var width = 0
    private(set) var height = 0
    private(set) var cost = 0

    private var elapsed: Int {
        Int((DispatchTime.now().uptimeNanoseconds - start) / 1_000)
    }

    private func recordLayout() {
        guard sceneUS == nil, let next = frames.latest[.storyNext], let close = frames.latest[.storyClose],
              let scene = frames.latest[.storyScene(.opening)], !scene.isEmpty,
              next.width >= 44, next.height >= 44, close.width >= 44, close.height >= 44 else { return }
        sceneUS = elapsed
    }

    private func observe(_ mount: YearInReviewPosterMount, display: YearInReviewPosterDisplay) {
        current = mount.token
        load = display.load
        visible = display.bitmaps.count
        if visible > 0 && motifUS == nil { motifUS = elapsed }
        if visible == 5 && cost == 0 {
            for bitmap in display.bitmaps.values {
                width = max(width, bitmap.image.width)
                height = max(height, bitmap.image.height)
                cost += bitmap.byteCost
            }
        }
    }

    func mount(_ model: YearInReviewModel, in window: YearInReviewHostingWindow) async throws {
        let sink = YearInReviewGeometrySink { [weak self] part, id, rect in
            self?.frames.record(part, instance: id, frame: rect)
            self?.recordLayout()
        }
        model.posterBinding.visualPresentation = { [weak self] mount, display in
            self?.observe(mount, display: display)
        }
        try await window.mountVisual(FilmYearMeasuredStory(model: model).environment(\.yearInReviewGeometry, sink))
        try await dataSafetyEventually("Vorspann mit bedienbaren Tasten") { self.sceneUS != nil }
    }

    func requestMissing(on page: YearInReviewStoryPage) async throws {
        try await dataSafetyEventually("Lokale Prüfung vor der Bildaktion") {
            self.current == page.reel.token && self.load != nil
        }
        try #require(visible == 0 && motifUS == nil)
        let tap = try #require(load)
        tap()
    }

    func requireDisplay(of page: YearInReviewStoryPage, model: YearInReviewModel) async throws {
        try await dataSafetyEventually("Alle Motive der aktuellen Szene") {
            self.current == page.reel.token && self.visible == page.reel.films.count
                && model.imageWorkersForTesting.isEmpty
        }
        try #require(model.storyPage?.token == page.token)
        try #require(load == nil)
    }
}
#endif
