internal import SwiftUI

/// Only offered by an active poster stage. No network request is tied
/// to appearance, a focus change, the window size or a chapter transition.
struct YearInReviewStoryLoadView: View {
    let display: YearInReviewPosterDisplay
    let style: YearInReviewStoryStyle

    var body: some View {
        if display.load != nil || display.loading || display.failed {
            VStack(spacing: 4) {
                Text(verbatim: explanation)
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("yearInReview.story.loadHelp")
                    .yearInReviewFootprint(.storyLoadHelp)
                if let load = display.load, !display.loading {
                    YearInReviewStoryButtonView(label: "Fehlende Bilder laden", symbol: "arrow.down.circle",
                                                id: "load", accent: style.accent) { load() }
                        .overlay {
                            RoundedRectangle(cornerRadius: 22).strokeBorder(style.accent, lineWidth: 1)
                                .allowsHitTesting(false).accessibilityHidden(true)
                        }
                        .accessibilityHint(Text(verbatim: notice))
                        .yearInReviewFootprint(.storyLoad)
                }
            }
            .padding(.top, 6)
        }
    }

    private let notice = "Beim Laden werden die Bildpfade der fehlenden Plakate an TMDB gesendet."

    private var explanation: String {
        if display.loading { return "Die fehlenden Plakate werden geladen." }
        if display.failed {
            let message = "Nicht alle Plakate konnten geladen werden. Die Titel bleiben sichtbar."
            return display.load == nil ? message : message + " " + notice
        }
        return notice
    }
}
