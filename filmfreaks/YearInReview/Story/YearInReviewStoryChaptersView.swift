import Foundation
internal import SwiftUI

struct YearInReviewStoryChaptersView: View {
    let page: YearInReviewStoryPage
    let style: YearInReviewStoryStyle
    let send: (YearInReviewStoryAction) -> Void
    @Environment(\.dynamicTypeSize) private var textSize
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !page.chaptersOpen {
                Text("Kapitel")
                    .font(.custom("PlayfairDisplay-Italic", size: 32, relativeTo: .title))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            Text(verbatim: "\(style.perspective) · \(page.year)")
                .font(YearInReviewStoryStyle.mono)
                .foregroundStyle(style.accent)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(page.scenes, id: \.self) { scene in
                chapter(scene)
            }
        }
        .padding(.horizontal, page.chaptersOpen ? 0 : 14)
    }

    private func chapter(_ scene: YearInReviewStoryScene) -> some View {
        let current = page.scene == scene
        let position = (page.scenes.firstIndex(of: scene) ?? 0) + 1
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 10))
        return Button { send(.jump(scene)) } label: {
            layout {
                Text(verbatim: String(format: "%02d", position))
                    .font(YearInReviewStoryStyle.mono)
                Text(verbatim: scene.title)
                    .font(YearInReviewStoryStyle.label)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if current { Image(systemName: "checkmark").font(.body.bold()) }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
            .foregroundStyle(current ? YearInReviewStoryStyle.midnight : YearInReviewStoryStyle.cream)
            .background(current ? style.accent : YearInReviewStoryStyle.navy, in: shape)
            .overlay {
                if !current {
                    shape.strokeBorder(YearInReviewStoryStyle.cream.opacity(accessibility.increasedContrast ? 1 : 0.4),
                                       lineWidth: accessibility.increasedContrast ? 2 : 1)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: "Kapitel \(position), \(scene.title)"))
        .accessibilityAddTraits(current ? .isSelected : [])
        .accessibilityIdentifier("yearInReview.story.chapter.\(scene.rawValue)")
        .yearInReviewFootprint(.storyChapter(scene))
    }
}
