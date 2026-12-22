import Foundation
internal import SwiftUI

struct YearInReviewDestination: View {
    let opening: YearInReviewOpening
    let clock: YearInReviewClock
    @Environment(\.yearInReviewImageClient) private var imageClient
    @Environment(\.yearInReviewCoverPolicy) private var coverPolicy
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var users: UserStore
    @State private var model: YearInReviewModel?

    var body: some View {
        Group {
            if let model {
                YearInReviewScreen(model: model)
                    .environment(\.yearInReviewPosterModel, model)
            } else {
                Text("Wird berechnet")
            }
        }
        .onAppear {
            model = opening.start(movies: movies, users: users, clock: clock, imageClient: imageClient,
                                  coverPolicy: coverPolicy)
        }
    }
}

private struct YearInReviewScreen: View {
    @ObservedObject var model: YearInReviewModel
    @State private var quizFeedback = false

    var body: some View {
        if let editor = model.cardEditor, let id = model.cardID {
            let revision = model.cardSession.preview.controlID
            YearInReviewCardEditorView(
                editor: editor,
                preview: model.previewControls(cardID: id),
                onToggle: {
                    guard model.cardSession.preview.controlID == revision else { return }
                    model.setCardOption($0, enabled: $1, cardID: id)
                },
                onClose: {
                    guard model.cardSession.preview.controlID == revision else { return }
                    model.closeCard(cardID: id)
                }
            )
            .navigationTitle("Karte zusammenstellen")
        } else if model.storyHidden && model.story.scene != nil {
            Color.clear.accessibilityHidden(true)
        } else if let page = model.storyPage {
            YearInReviewStoryView(page: page) { action in
                guard model.story.reelID == page.reel.token else { return }
                model.sendStory(action, token: page.token)
                guard DataSafetyRuntime.allowsLiveServices,
                      let current = model.storyPage, current.token != page.token else { return }
                switch action {
                case .answerQuiz where page.quiz?.revealed == false && current.quiz?.revealed == true,
                     .answerMemory where page.memory?.revealed == false && current.memory?.canRetry == true:
                    quizFeedback.toggle()
                default: break
                }
            }
            .sensoryFeedback(.selection, trigger: quizFeedback)
        } else {
            report
        }
    }

    private var report: some View {
        let token = model.generation
        let phase = model.visiblePhase
        let profile = model.profile
        let reportControl = model.story.token
        let reel = model.entryReel
        let ready = reel != nil
        let retryVisible = phase == .unavailable
        let current: () -> Bool = {
            model.acceptsReport(generation: token, control: reportControl)
        }
        // Keep the title during a year change or rename. A retired profile
        // has already returned to the club before the next view update.
        let showPersonal = model.perspective == .personal && (profile != nil || phase == .loading)
        return YearInReviewContentView(
            phase: phase,
            onSelect: { year in
                if current() { model.select(year: year, generation: token) }
            },
            onRetry: {
                guard retryVisible, current() else { return }
                model.retry()
            },
            profile: profile, personal: model.personal, isPersonalRequested: showPersonal,
            onPerspective: { choice in
                if current() { model.select(perspective: choice, generation: token) }
            },
            onOpenCard: model.canOpenCard ? {
                if current() { model.openCard(generation: token) }
            } : nil,
            onStartStory: ready ? {
                if current() { model.startStory(generation: token) }
            } : nil,
            onShowNumbers: ready ? {
                if current() { model.showStoryNumbers(generation: token) }
            } : nil,
            numbersRequest: model.story.numbersRequest
        )
        .environment(\.yearInReviewEntryReel, reel)
        .environment(\.yearInReviewPersonalMonths, model.personalMonths)
        .navigationTitle(showPersonal ? "Mein Jahr" : "Unser Jahr")
    }
}
