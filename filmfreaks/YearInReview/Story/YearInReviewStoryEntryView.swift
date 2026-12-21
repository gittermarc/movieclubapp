import Foundation
internal import SwiftUI

/// The two actions sit below the existing measured film count, in its own perspective.
struct YearInReviewStoryEntryView: View {
    let personal: Bool
    let start: () -> Void
    let numbers: () -> Void
    @Environment(\.yearInReviewEntryReel) private var entryReel
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction
    @MovieDetailAccessibility private var accessibility
    @ScaledMetric(relativeTo: .headline) private var column: CGFloat = 112

    var body: some View {
        let style = YearInReviewStoryStyle(personal: personal)
        VStack(spacing: 4) {
            if let reel = entryReel, !reel.films.isEmpty {
                compactFan(reel, style: style)
            }
            controls(style: style)
        }
        .padding(6)
        .background {
            YearInReviewStoryBackdropView(scene: .opening, style: style)
                .clipShape(RoundedRectangle(cornerRadius: 18))
        }
        .overlay {
            if accessibility.increasedContrast {
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(style.accent, lineWidth: 2)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }

    private func compactFan(_ reel: YearInReviewReel, style: YearInReviewStoryStyle) -> some View {
        GeometryReader { proxy in
            let limit = YearInReviewPosterLayout(width: 200, count: reel.films.count)
            let width = max(1, min(proxy.size.width, 200 * proxy.size.height / limit.fanHeight))
            let layout = YearInReviewPosterLayout(width: width, count: reel.films.count)
            YearInReviewPosterStage(reel: reel, posterWidth: layout.posterWidth) { display in
                let gallery = YearInReviewPosterGallery(reel: reel, display: display)
                YearInReviewPosterFanView(layout: layout, gallery: gallery, animate: false, accent: style.accent)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: "Filmauswahl · \(gallery.titles)"))
                    .accessibilityValue(Text(verbatim: gallery.status))
                    .accessibilityIdentifier("yearInReview.story.montage")
            }
        }
        .frame(height: 106)
        .yearInReviewFootprint(.storyMontage)
    }

    private func controls(style: YearInReviewStoryStyle) -> some View {
        StatsMetricGrid(minimumColumnWidth: column, spacing: 6,
                        forceSingleColumn: textSize.isAccessibilitySize, direction: direction) {
            Button(action: start) {
                HStack(spacing: 5) {
                    if !textSize.isAccessibilitySize {
                        Image(systemName: "play.fill").font(.caption).accessibilityHidden(true)
                    }
                    Text("Film ab!")
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(YearInReviewStoryStyle.midnight)
                .background(style.accent, in: RoundedRectangle(cornerRadius: 13))
                .contentShape(Rectangle())
            }
            .accessibilityLabel("Film ab!")
            .accessibilityHint("Öffnet den Rückblick zum Durchblättern.")
            .accessibilityIdentifier("yearInReview.story.start")
            .yearInReviewFootprint(.storyStart)

            Button(action: numbers) {
                Text("Alle Zahlen")
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(YearInReviewStoryStyle.cream)
                    .contentShape(Rectangle())
            }
            .accessibilityHint("Springt zur vollständigen Jahresauswertung.")
            .accessibilityIdentifier("yearInReview.story.numbers")
            .yearInReviewFootprint(.storyNumbers)
        }
        .buttonStyle(.plain)
        .font(YearInReviewStoryStyle.label)
        .multilineTextAlignment(.center)
    }
}

/// A unique destination in either report. No second interactive copy of the figures.
struct YearInReviewNumbersAnchor: ViewModifier {
    enum Target: Hashable { case films }
    let request: UUID?
    @AccessibilityFocusState private var focused: Bool

    func body(content: Content) -> some View {
        content
            .accessibilityFocused($focused)
            .id(Target.films)
            .onChange(of: request, initial: true) { _, value in
                if value != nil { focused = true }
            }
    }
}
