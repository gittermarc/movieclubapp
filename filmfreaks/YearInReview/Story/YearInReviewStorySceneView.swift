import CoreGraphics
import Foundation
internal import SwiftUI

struct YearInReviewStorySceneView: View {
    let page: YearInReviewStoryPage
    let style: YearInReviewStoryStyle
    let layout: YearInReviewPosterLayout
    let display: YearInReviewPosterDisplay
    let size: YearInReviewStorySize
    let send: (YearInReviewStoryAction) -> Void
    @Environment(\.layoutDirection) private var direction
    @AccessibilityFocusState private var atCalendar: Bool
    @MovieDetailAccessibility private var accessibility
    @State private var entered = false

    var body: some View {
        switch page.scene {
        case .opening, .calendar:
            posterPage(layout: layout, display: display)
        case .quiz, .genres, .award:
            clubPage
        case .memory, .twin, .personalAward:
            personalPage
        case .credits:
            if let credits = page.reel.credits {
                YearInReviewCreditsView(credits: credits, year: page.year, token: page.reel.token,
                                        layout: YearInReviewCreditLayout(size: size),
                                        display: display, send: send)
                    .simultaneousGesture(swipe)
            }
        case .finale:
            surface(finale, label: "Jahreskarte \(page.year). \(cardHelp)")
        }
    }

    private var personalPage: some View {
        let art = YearInReviewClubLayout(size: size, page: page)
        let heading = YearInReviewPersonalHeading(layout: art, display: display)
        let gallery = YearInReviewPosterGallery(reel: page.reel, display: display)
        return VStack(spacing: 13) {
            surface(heading, label: heading.label, status: page.scene == .twin ? "" : gallery.status)
            if page.scene == .memory, let memory = page.memory, !memory.revealed {
                YearInReviewGradeBallot(choices: memory.choices, size: size) { guess in
                    send(.answerMemory(guess, token: page.reel.token))
                }
            } else if let personal = page.personal {
                YearInReviewPersonalResults(personal: personal, layout: art, display: display)
                    .contentShape(Rectangle())
                    .simultaneousGesture(swipe)
            }
        }
        .multilineTextAlignment(.center)
        .font(YearInReviewStoryStyle.copy)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var clubPage: some View {
        let art = YearInReviewClubLayout(size: size, page: page)
        let heading = YearInReviewClubHeading(layout: art, display: display)
        let gallery = YearInReviewPosterGallery(reel: page.reel, display: display)
        return VStack(spacing: 13) {
            surface(heading, label: heading.label, status: gallery.status)
            if art.isQuestion, let quiz = page.quiz {
                YearInReviewClubBallot(films: quiz.choices, display: display,
                                       stacked: art.stacksChoices, width: art.posterWidth,
                                       accent: style.accent) { guess in
                    send(.answerQuiz(guess, token: page.reel.token))
                }
            } else if let club = page.club {
                YearInReviewClubResults(club: club, layout: art, display: display)
                    .contentShape(Rectangle())
                    .simultaneousGesture(swipe)
            }
        }
        .multilineTextAlignment(.center)
        .font(YearInReviewStoryStyle.copy)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func posterPage(layout: YearInReviewPosterLayout, display: YearInReviewPosterDisplay) -> some View {
        let gallery = YearInReviewPosterGallery(reel: page.reel, display: display)
        let text = YearInReviewStoryBilling(page: page)
        return VStack(spacing: 12) {
            if page.scene == .opening {
                let opening = YearInReviewStoryOpeningView(page: page, style: style, layout: layout,
                                                          gallery: gallery, animate: display.animateFan)
                surface(opening, label: text.openingLabel(titles: gallery.titles), status: gallery.status)
            } else if let month = page.reel.month {
                let strip = YearInReviewFilmStripView(page: page, month: month, layout: layout,
                                                      gallery: gallery, style: style)
                surface(strip, label: text.calendarLabel(month: month), status: gallery.status)
                    .accessibilityFocused($atCalendar)
                    .onChange(of: page.reel.token) { _, _ in atCalendar = true }
                YearInReviewFilmCalendarControlsView(reel: page.reel, style: style, size: size, send: send)
            }
        }
    }

    /// Keep the swipe target separate from month, page and download controls.
    /// The accessibility reading follows the same order as the visible films.
    private func surface<V: View>(_ art: V, label: String, status: String = "") -> some View {
        art
            .font(YearInReviewStoryStyle.copy)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .scaleEffect(page.scene == .opening || entered || accessibility.reduceMotion ? 1 : 0.975)
            .onAppear {
                guard page.scene != .opening, !entered else { return }
                if accessibility.reduceMotion {
                    entered = true
                } else {
                    withAnimation(.easeOut(duration: 0.22)) { entered = true }
                }
            }
            .contentShape(Rectangle())
            .simultaneousGesture(swipe)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: label))
            .accessibilityValue(Text(verbatim: status))
            .accessibilityIdentifier("yearInReview.story.\(page.scene.rawValue)")
            .yearInReviewFootprint(.storyScene(page.scene))
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 28, coordinateSpace: .local)
            .onEnded { event in
                let delta = event.translation
                guard event.startLocation.x > 24, event.startLocation.x < size.artWidth - 24,
                      abs(delta.width) >= 44, abs(delta.width) > 1.8 * abs(delta.height) else { return }
                let forward = direction == .leftToRight ? delta.width < 0 : delta.width > 0
                if forward && page.scene != page.scenes.last {
                    send(.next)
                } else if !forward && page.scene != page.scenes.first {
                    send(.previous)
                }
            }
    }

    private var cardHelp: String {
        "Wähle bis zu drei Highlights für deine Jahreskarte. Vor dem Teilen kannst du alles noch einmal prüfen."
    }

    private var finale: some View {
        VStack(spacing: 16) {
            Text("Zum Mitnehmen")
                .font(.custom("PlayfairDisplay-Italic", size: max(1, min(46, size.artWidth * 0.13)), relativeTo: .title))
            YearInReviewStoryCinemaView(year: page.year)
            Text(verbatim: cardHelp)
        }
    }
}
