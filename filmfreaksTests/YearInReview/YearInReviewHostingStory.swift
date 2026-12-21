#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

/// Mount the same pages and commands as the statistics destination. The
/// expected chapter list comes from hand-counted fixtures, not from the view.
@MainActor
struct YearInReviewHostingStory {
    private typealias Part = YearInReviewLayoutPart
    let window: YearInReviewHostingWindow
    let width: Int

    func check(_ model: YearInReviewModel, scenes: [YearInReviewStoryScene],
               perspective: YearInReviewPerspective, canChange: Bool) async throws {
        model.startStory(generation: model.generation)
        let header: [Part] = canChange ? [.storyClose, .storyPerspective] : [.storyClose]
        let headings: [Part] = [.storyHeading, .storyProgress]
        let chapters = scenes.map { Part.storyChapter($0) }
        let navigation: [Part] = width >= 720 ? chapters : [.storyChapters]

        for (index, scene) in scenes.enumerated() {
            let page = try #require(model.storyPage)
            try #require(page.perspective == perspective && page.canChangePerspective == canChange)
            try #require(page.scenes == scenes && page.scene == scene && !page.chaptersOpen)
            var actions = header + navigation + [.storyAllNumbers]
            if index > 0 { actions.append(.storyPrevious) }
            let last = index + 1 == scenes.count
            actions.append(last ? .storyRestart : .storyNext)
            if scene == .finale { actions.append(.storyCard) }
            try await mount(page, model: model, actions: actions, texts: headings + [.storyScene(scene)])
            model.sendStory(last ? .showChapters : .next, token: page.token)
        }

        // A chapter list opened on a narrow device can stay open on rotation.
        let menu = try #require(model.storyPage)
        try #require(menu.chaptersOpen && menu.scene == scenes.last)
        try await mount(menu, model: model, actions: header + chapters + [.storyBackToScene], texts: headings)
        model.sendStory(.hideChapters, token: menu.token)
        let restored = try #require(model.storyPage)
        try #require(!restored.chaptersOpen && restored.scene == menu.scene)
        model.sendStory(.close, token: restored.token)
        #expect(model.storyPage == nil)
    }

    private func mount(_ page: YearInReviewStoryPage, model: YearInReviewModel,
                       actions: [Part], texts: [Part]) async throws {
        let name = page.chaptersOpen ? "Kapitel" : page.scene.rawValue
        try await window.check("Film ab! · \(page.perspective) · \(name)", actions: actions, texts: texts) {
            YearInReviewStoryView(page: page, send: { model.sendStory($0, token: page.token) })
        }
        #expect(model.storyPage == page)
    }
}
#endif
