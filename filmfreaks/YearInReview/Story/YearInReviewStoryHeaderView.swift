import Foundation
internal import SwiftUI

struct YearInReviewStoryHeaderView: View {
    let page: YearInReviewStoryPage
    let style: YearInReviewStoryStyle
    let size: YearInReviewStorySize
    let send: (YearInReviewStoryAction) -> Void
    @AccessibilityFocusState private var atHeading: Bool
    @MovieDetailAccessibility private var accessibility

    private var position: Int { (page.scenes.firstIndex(of: page.scene) ?? 0) + 1 }
    private var heading: String {
        if page.chaptersOpen { return "Kapitel" }
        return page.scene == .credits ? "Dein Abspann" : page.scene.title
    }

    var body: some View {
        let layout = size.stacksControls ? AnyLayout(VStackLayout(spacing: 4)) : AnyLayout(HStackLayout(spacing: 4))
        VStack(spacing: 6) {
            segments
            layout {
                perspective
                if !size.stacksControls { Spacer(minLength: 0) }
                HStack(spacing: 4) {
                    if size.textSize.isAccessibilitySize { Spacer(minLength: 0) }
                    Text(verbatim: String(format: "%02d / %02d", position, page.scenes.count))
                        .font(YearInReviewStoryStyle.mono)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(Text(verbatim: "Kapitel \(position) von \(page.scenes.count)"))
                        .accessibilityIdentifier("yearInReview.story.progress")
                        .yearInReviewFootprint(.storyProgress)
                    if !size.hasIndex && !page.chaptersOpen {
                        YearInReviewStoryIconView(symbol: "list.bullet", label: "Kapitel anzeigen",
                                                  id: "chapters") { send(.showChapters) }
                            .yearInReviewFootprint(.storyChapters)
                    }
                    YearInReviewStoryIconView(symbol: "xmark", label: "Rückblick schließen",
                                              id: "close") { send(.close) }
                        .yearInReviewFootprint(.storyClose)
                }
            }
            HStack(spacing: 12) {
                rule
                Text(verbatim: heading)
                    .tracking(1.4)
                    .textCase(.uppercase)
                    .font(YearInReviewStoryStyle.mono)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .layoutPriority(1)
                    .accessibilityLabel(Text(verbatim: heading))
                    .accessibilityValue(Text(verbatim: "\(style.perspective), \(page.cutoff)"))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("yearInReview.story.heading")
                    .accessibilityFocused($atHeading)
                    .onAppear { atHeading = true }
                    .yearInReviewFootprint(.storyHeading)
                rule
            }
            .foregroundStyle(style.accent)
        }
    }

    private var rule: some View {
        Rectangle()
            .frame(height: 1)
            .opacity(accessibility.increasedContrast ? 1 : 0.4)
            .accessibilityHidden(true)
    }

    private var segments: some View {
        HStack(spacing: 5) {
            ForEach(page.scenes, id: \.self) { scene in
                let reached = (page.scenes.firstIndex(of: scene) ?? 0) < position
                Capsule()
                    .fill(reached ? style.accent : YearInReviewStoryStyle.cream.opacity(accessibility.increasedContrast ? 0.55 : 0.28))
                    .frame(height: page.scene == scene ? 5 : 3)
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder private var perspective: some View {
        if page.canChangePerspective {
            Button { send(.changePerspective) } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.left.arrow.right").accessibilityHidden(true)
                    name
                }
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: "Zu „\(style.other)“ wechseln"))
            .accessibilityValue(Text(verbatim: style.perspective))
            .accessibilityIdentifier("yearInReview.story.perspective")
            .yearInReviewFootprint(.storyPerspective)
        } else {
            name
        }
    }

    private var name: some View {
        Text(verbatim: style.perspective)
            .font(YearInReviewStoryStyle.label)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }
}
