import CoreGraphics
internal import SwiftUI

/// Buttons differ only by their printed value. The solution and the other
/// members' scores are deliberately absent from the question's input.
struct YearInReviewGradeBallot: View {
    let choices: [Int]
    let size: YearInReviewStorySize
    let choose: (Int?) -> Void
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        let placement = size.stacksControls
            ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 18))
        VStack(spacing: 13) {
            placement {
                ForEach(Array(choices.enumerated()), id: \.offset) { index, value in
                    grade(value, at: index)
                }
            }
            Text("Tippe auf deine damalige Note von 1 bis 10.")
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)
            YearInReviewStoryButtonView(label: "Auflösen", symbol: "eye", id: "revealMemory",
                                        accent: YearInReviewStoryStyle.mint, primary: true) { choose(nil) }
                .accessibilityHint("Zeigt deine Note und den Vergleich ohne eigenen Tipp.")
                .yearInReviewFootprint(.storyReveal)
        }
    }

    private func grade(_ value: Int, at index: Int) -> some View {
        let width = min(84, max(48, (size.artWidth - 36) * 0.25))
        let label = "\(value) von 10"
        return Button {
            choose(value)
        } label: {
            Group {
                if size.stacksControls {
                    // Even at AX5 the two-digit option fits on the same line
                    // as every other choice. VoiceOver reads the full scale.
                    Text(verbatim: String(value))
                        .font(YearInReviewStoryStyle.label)
                        .monospacedDigit()
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, minHeight: 50)
                } else {
                    Text(verbatim: String(value))
                        .font(.custom("BebasNeue-Regular", size: width * 0.54, relativeTo: .largeTitle))
                        .frame(width: width, height: width)
                }
            }
            .foregroundStyle(YearInReviewStoryStyle.cream)
            .overlay {
                Capsule().strokeBorder(YearInReviewStoryStyle.mint, lineWidth: accessibility.increasedContrast ? 3 : 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityHint("Zeigt die Auflösung ohne die Bewertung zu ändern.")
        .accessibilityIdentifier("yearInReview.story.grade.\(index)")
        .yearInReviewFootprint(.storyChoice(index))
    }
}
