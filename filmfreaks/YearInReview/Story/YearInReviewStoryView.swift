import CoreGraphics
internal import SwiftUI

/// One mounted page at a time. The opening owns every action. A new token
/// resets scrolling, accessibility focus, pending gestures and transient effects.
struct YearInReviewStoryView: View {
    let page: YearInReviewStoryPage
    let send: (YearInReviewStoryAction) -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        GeometryReader { proxy in
            let size = YearInReviewStorySize(viewport: proxy.size, textSize: textSize)
            ScrollView {
                composition(size)
                    .padding(.vertical, size.inset)
                    .frame(maxWidth: .infinity)
                    .yearInReviewFootprint(.page)
            }
            .scrollBounceBehavior(.basedOnSize)
            .id(page.token)
            .accessibilityIdentifier("yearInReview.story.scroll")
            .accessibilityAction(.escape) { send(page.chaptersOpen ? .hideChapters : .close) }
        }
        .lineLimit(nil)
        .foregroundStyle(YearInReviewStoryStyle.cream)
        .background(YearInReviewStoryStyle.midnight)
        .navigationTitle("Film ab!")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(YearInReviewStoryStyle.midnight, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    @ViewBuilder
    private func composition(_ size: YearInReviewStorySize) -> some View {
        let opening = page.scene == .opening
        let budget = max(size.artWidth * 0.81, (size.height - 385) / 0.87)
        let fanWidth = max(1, min(460, size.artWidth, budget))
        let art = YearInReviewPosterLayout(width: opening ? fanWidth : size.artWidth,
                                           count: page.reel.films.count)
        if page.reel.permitsExplicitLoad {
            let width = posterWidth(size, art: art)
            YearInReviewPosterStage(reel: page.reel, posterWidth: width) { display in
                stage(size, art: art, display: display)
            }
        } else {
            stage(size, art: art, display: YearInReviewPosterDisplay())
        }
    }

    private func posterWidth(_ size: YearInReviewStorySize, art: YearInReviewPosterLayout) -> CGFloat {
        switch page.scene {
        case .opening: art.posterWidth
        case .calendar: art.stripWidth
        case .credits: YearInReviewCreditLayout(size: size).cover
        case .quiz, .genres, .award, .memory, .personalAward:
            YearInReviewClubLayout(size: size, page: page).posterWidth
        case .twin, .finale: 0
        }
    }

    private func portrait(_ display: YearInReviewPosterDisplay) -> Image? {
        guard let film = page.reel.films.first else { return nil }
        switch page.scene {
        case .award where page.club?.awardCount == 1,
             .personalAward where page.personal?.awardCount == 1,
             .memory where page.memory?.revealed == false || page.personal?.gapCount == 1:
            break
        default:
            return nil
        }
        return display.image(for: film)
    }

    private func stage(_ size: YearInReviewStorySize, art: YearInReviewPosterLayout,
                       display: YearInReviewPosterDisplay) -> some View {
        let style = YearInReviewStoryStyle(personal: page.perspective == .personal)
        let layout = size.sideBySide
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 24)) : AnyLayout(VStackLayout(spacing: 20))
        let actionSpace: CGFloat = page.reel.permitsExplicitLoad ? 92 : 0
        return layout {
            VStack(spacing: 0) {
                // Optional controls follow the navigation. Loading a missing
                // image cannot change the measured height above these controls.
                VStack(spacing: 0) {
                    YearInReviewStoryHeaderView(page: page, style: style, size: size, send: send)
                    Spacer(minLength: 18)
                    if page.chaptersOpen {
                        YearInReviewStoryChaptersView(page: page, style: style, send: send)
                    } else {
                        YearInReviewStorySceneView(page: page, style: style, layout: art,
                                                   display: display, size: size, send: send)
                    }
                    Spacer(minLength: 18)
                    YearInReviewStoryFooterView(page: page, style: style, size: size, send: send)
                }
                .frame(minHeight: max(0, size.height - 32 - actionSpace))
                YearInReviewStoryLoadView(display: display, style: style)
            }
            .padding(.horizontal, size.gutter)
            .padding(.vertical, 16)
            .frame(width: size.width)
            .frame(minHeight: size.height, alignment: .top)
            .background {
                YearInReviewStoryBackdropView(scene: page.scene, style: style, portrait: portrait(display))
            }
            .clipShape(RoundedRectangle(cornerRadius: size.hasIndex ? 26 : 0, style: .continuous))

            if size.hasIndex && !page.chaptersOpen {
                YearInReviewStoryChaptersView(page: page, style: style, send: send)
                    .frame(width: size.sideBySide ? size.indexWidth : size.width)
            }
        }
    }
}
