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

    private func composition(_ size: YearInReviewStorySize) -> some View {
        let style = YearInReviewStoryStyle(personal: page.perspective == .personal)
        let layout = size.sideBySide ? AnyLayout(HStackLayout(spacing: 24)) : AnyLayout(VStackLayout(spacing: 20))
        return layout {
            VStack(spacing: 0) {
                YearInReviewStoryHeaderView(page: page, style: style, size: size, send: send)
                Spacer(minLength: 18)
                if page.chaptersOpen {
                    YearInReviewStoryChaptersView(page: page, style: style, send: send)
                } else {
                    YearInReviewStorySceneView(page: page, style: style, size: size, send: send)
                }
                Spacer(minLength: 18)
                YearInReviewStoryFooterView(page: page, style: style, size: size, send: send)
            }
            .padding(.horizontal, size.gutter)
            .padding(.vertical, 16)
            .frame(width: size.width)
            .frame(minHeight: size.height)
            .background { YearInReviewStoryBackdropView(scene: page.scene, style: style) }
            .clipShape(RoundedRectangle(cornerRadius: size.hasIndex ? 26 : 0, style: .continuous))

            if size.hasIndex && !page.chaptersOpen {
                YearInReviewStoryChaptersView(page: page, style: style, send: send)
                    .frame(width: size.sideBySide ? size.indexWidth : size.width)
            }
        }
    }
}
