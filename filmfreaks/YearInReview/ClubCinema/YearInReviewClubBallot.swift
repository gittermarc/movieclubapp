import CoreGraphics
import Foundation
internal import SwiftUI

/// All three buttons have the same appearance, hint, hit area and semantics.
/// The solution and its evidence are absent from this view's input.
struct YearInReviewClubBallot: View {
    let films: [YearInReviewPosterFilm]
    let display: YearInReviewPosterDisplay
    let stacked: Bool
    let width: CGFloat
    let accent: Color
    let choose: (UUID?) -> Void

    var body: some View {
        let placement = stacked
            ? AnyLayout(VStackLayout(spacing: 18))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
        VStack(spacing: 14) {
            placement {
                ForEach(Array(films.enumerated()), id: \.element.id) { index, film in
                    choice(film, at: index)
                }
            }
            Text("Tippe auf ein Plakat oder lass dir die Lösung zeigen.")
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)
            YearInReviewStoryButtonView(label: "Auflösen", symbol: "eye", id: "quiz.reveal",
                                        accent: accent, primary: true) { choose(nil) }
                .accessibilityHint("Zeigt die Lösung ohne eigenen Tipp.")
                .yearInReviewFootprint(.storyReveal)
        }
    }

    private func choice(_ film: YearInReviewPosterFilm, at index: Int) -> some View {
        Button {
            choose(film.id)
        } label: {
            VStack(spacing: 10) {
                YearInReviewPosterView(film: film, image: display.image(for: film),
                                      width: width, position: index)
                    .shadow(color: .black.opacity(0.52), radius: 5, y: 4)
                    .yearInReviewFootprint(.storyChoice(index))
                Text(verbatim: film.title)
                    .font(YearInReviewStoryStyle.label)
                    .fixedSize(horizontal: false, vertical: true)
                    .yearInReviewFootprint(.storyChoiceTitle(index))
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: film.title))
        .accessibilityHint("Wählt diesen Film und zeigt die Lösung.")
        .accessibilityIdentifier("yearInReview.story.quiz.choice.\(index)")
    }
}
