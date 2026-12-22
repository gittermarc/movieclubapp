import Combine
import Foundation

extension YearInReviewModel {
    private var storyFacts: YearInReviewStoryFacts? {
        guard !storyHidden, !cardSession.hasDraft, let snapshot else { return nil }
        return YearInReviewStoryFacts(
            club: snapshot.report, perspective: perspective, profile: profile?.id,
            personal: personal?.report, canOpenCard: canOpenCard
        )
    }

    var entryReel: YearInReviewReel? {
        guard story.scene == nil, storyFacts != nil, let calendar = selectedFilmCalendar else { return nil }
        return YearInReviewReel(calendar: calendar, cursor: story)
    }

    var canStartStory: Bool { entryReel != nil }

    /// Also validate the short-lived control. A brief read interruption need
    /// not invalidate the expensive report or change its generation.
    func acceptsReport(generation stamp: UUID, control: UUID) -> Bool {
        guard !storyHidden, !cardSession.hasDraft, stamp == generation,
              control == story.token, storyPage == nil else { return false }
        return control == story.token
    }

    var storyPage: YearInReviewStoryPage? {
        guard let scene = story.scene, let facts = storyFacts,
              facts.scenes.contains(scene), let snapshot, let calendar = selectedFilmCalendar else { return nil }
        let isClubScene = scene == .quiz || scene == .genres || scene == .award
        let club = isClubScene && !story.chaptersOpen ? selectedClubScenes : nil
        let quiz = scene == .quiz ? club.map { YearInReviewQuiz(club: $0, run: story.quizRun) } : nil
        // Until a deliberate reveal, the SwiftUI hierarchy receives only the
        // alternatives. The solution and the votes remain with the owner.
        let visible = quiz?.revealed == false ? nil : club
        let evidence = story.chaptersOpen ? nil : selectedPersonalScenes?.visible(in: scene)
        let memory = scene == .memory ? evidence.flatMap { YearInReviewMemory(personal: $0, run: story.quizRun) } : nil
        let disclosed = memory?.revealed == false ? nil : evidence
        guard let reel = YearInReviewReel(calendar: calendar, cursor: story,
                                          club: visible, quiz: quiz, personal: disclosed, memory: memory,
                                          creditPage: currentCreditPage) else { return nil }
        return YearInReviewStoryPage(
            year: snapshot.report.year, perspective: perspective,
            filmCount: facts.films, highlightCount: facts.highlight,
            canChangePerspective: profile != nil, scenes: facts.scenes,
            scene: scene, chaptersOpen: story.chaptersOpen, token: story.token,
            cutoff: YearInReviewViewText.cutoff(snapshot),
            activeMemberCount: perspective == .club ? snapshot.report.totals.activeMemberCount : 0,
            reel: reel, club: visible, quiz: quiz, personal: disclosed, memory: memory
        )
    }

    func startStory(generation token: UUID) {
        guard generation == token, canStartStory, let first = storyFacts?.scenes.first else { return }
        // Retire the report's year menu, perspective and editor callbacks.
        leaveCardTarget()
        story.reset(to: first, premiere: true)
    }

    func showStoryNumbers(generation token: UUID) {
        guard generation == token, canStartStory else { return }
        objectWillChange.send()
        invalidateImages()
        story.reset(numbers: true)
    }

    func sendStory(_ action: YearInReviewStoryAction, token: UUID) {
        guard token == story.token, let page = storyPage, page.token == token else { return }
        let next: YearInReviewStoryCursor?
        switch action {
        case .answerQuiz:
            next = selectedClubScenes.flatMap { story.answering(action, on: page, club: $0) }
        case .answerMemory, .retryMemory:
            next = selectedPersonalScenes.flatMap { story.recalling(action, on: page, personal: $0) }
        case .selectCreditPerson, .selectCreditRole, .selectCreditPage:
            next = story.choosingCredit(action, on: page)
        default:
            next = story.moving(action, in: page.scenes, token: token) ?? story.selecting(action, on: page.reel)
        }
        if let next {
            objectWillChange.send()
            switch action {
            case .selectCreditPerson, .selectCreditPage: retireCreditPage()
            default: invalidateImages()
            }
            story = next
            return
        }
        switch action {
        case .changePerspective where page.canChangePerspective:
            select(perspective: page.perspective == .club ? .personal : .club, generation: generation)
        case .openCard where page.scene == .finale && !page.chaptersOpen:
            openCard(generation: generation)
            if cardSession.hasDraft { story.reset(to: page.scene) }
        case .allNumbers, .close:
            leaveCardTarget()
            story.reset(numbers: action == .allNumbers)
        default:
            break
        }
    }

    var storyHidden: Bool { storyCovered || storyBackgrounded }

    /// Shell coverage and scene lifetime are independent. Changing one of them
    /// cannot authorize work while the other still hides the opening.
    func setStoryCovered(_ value: Bool) {
        guard storyCovered != value else { return }
        storyCovered = value
        refreshStoryVisibility()
    }

    func setStoryBackgrounded(_ value: Bool) {
        guard storyBackgrounded != value else { return }
        storyBackgrounded = value
        refreshStoryVisibility()
    }

    private func refreshStoryVisibility() {
        objectWillChange.send()
        invalidateImages()
        story = story.retiringControls()
        if storyHidden {
            // A mounted activity may temporarily take the scene out of focus.
            // Its original share session governs dismissal and admission.
            if storyCovered || !cardSession.preview.share.busy { leaveCardTarget() }
        } else {
            refreshTime()
        }
    }
}
