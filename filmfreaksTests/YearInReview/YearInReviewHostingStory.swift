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
               perspective: YearInReviewPerspective, canChange: Bool,
               calendar: YearInReviewHostingMonth) async throws {
        model.startStory(generation: model.generation)
        let header: [Part] = canChange ? [.storyClose, .storyPerspective] : [.storyClose]
        let headings: [Part] = [.storyHeading, .storyProgress]
        let chapters = scenes.map { Part.storyChapter($0) }

        for (index, scene) in scenes.enumerated() {
            let page = try #require(model.storyPage)
            try #require(page.perspective == perspective && page.canChangePerspective == canChange)
            try #require(page.scenes == scenes && page.scene == scene && !page.chaptersOpen)
            try await checkScene(page, model: model, calendar: scene == .calendar ? calendar : nil,
                                 moment: YearInReviewHostingMoment.september(scene))
            model.sendStory(index + 1 == scenes.count ? .showChapters : .next, token: page.token)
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

    func checkScene(_ page: YearInReviewStoryPage, model: YearInReviewModel,
                    calendar: YearInReviewHostingMonth? = nil, moment: YearInReviewHostingMoment? = nil,
                    probe: YearInReviewPosterProbe? = nil) async throws {
        let index = try #require(page.scenes.firstIndex(of: page.scene))
        var actions: [Part] = [.storyClose, .storyAllNumbers]
        var texts: [Part] = [.storyHeading, .storyProgress, .storyScene(page.scene)]
        if page.canChangePerspective { actions.append(.storyPerspective) }
        if width >= 720 {
            actions += page.scenes.map { Part.storyChapter($0) }
        } else {
            actions.append(.storyChapters)
        }
        if index > 0 { actions.append(.storyPrevious) }
        actions.append(index + 1 == page.scenes.count ? .storyRestart : .storyNext)
        if page.scene == .finale { actions.append(.storyCard) }
        if page.scene == .calendar {
            let expected = try #require(calendar)
            try expected.verify(page.reel)
            actions += expected.actions
            texts += expected.texts
        }
        if page.scene == .credits {
            let credits = try #require(page.reel.credits)
            if credits.roles.count > 1 { actions += credits.roles.map { Part.creditRole($0) } }
            if credits.people.count > 1 { actions += credits.people.indices.map { Part.creditPerson($0) } }
            texts += credits.films.indices.map { Part.creditFilm($0) }
            if credits.pages > 1 {
                texts.append(.storyPagePosition)
                if credits.page > 0 { actions.append(.storyPagePrevious) }
                if credits.page + 1 < credits.pages { actions.append(.storyPageNext) }
            }
        }
        if let moment {
            try moment.verify(page)
            actions += moment.actions
            texts += moment.texts
        }
        if let probe {
            texts.append(.storyLoadHelp)
            switch probe {
            case .available, .failed: actions.append(.storyLoad)
            case .loading: break
            }
        }
        try await mount(page, model: model, actions: actions, texts: texts, probe: probe)
    }

    private func mount(_ page: YearInReviewStoryPage, model: YearInReviewModel,
                       actions: [Part], texts: [Part], probe: YearInReviewPosterProbe? = nil) async throws {
        let name = page.chaptersOpen ? "Kapitel" : page.scene.rawValue
        let label = "Film ab! · \(page.perspective) · \(name) · Seite \(page.reel.pageIndex + 1) · \(String(describing: probe))"
        try await window.check(label, actions: actions, texts: texts) {
            YearInReviewStoryView(page: page) { action in
                guard model.story.reelID == page.reel.token else { return }
                model.sendStory(action, token: page.token)
            }
            .environment(\.yearInReviewPosterProbe, probe)
        }
        #expect(model.storyPage == page)
    }
}
#endif
