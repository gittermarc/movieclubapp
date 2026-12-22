import CoreGraphics
internal import SwiftUI

struct YearInReviewCreditFilms: View {
    let credits: YearInReviewCreditPage
    let layout: YearInReviewCreditLayout
    let display: YearInReviewPosterDisplay
    let selectPage: (Int) -> Void

    var body: some View {
        let stack = layout.vertical || credits.films.contains { $0.title.count > 14 }
        let placement = stack
            ? AnyLayout(VStackLayout(spacing: 16)) : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        VStack(spacing: 12) {
            placement {
                ForEach(Array(credits.films.enumerated()), id: \.element.id) { index, film in
                    VStack(spacing: 8) {
                        YearInReviewPosterView(film: film, image: display.image(for: film),
                                               width: layout.cover, position: index)
                            .shadow(color: .black.opacity(0.50), radius: 5, y: 4)
                        Text(verbatim: film.title)
                            .font(.custom("DMSans-Bold", size: 14, relativeTo: .subheadline))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: stack ? .infinity : layout.cover + 8)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: film.title))
                    .accessibilityIdentifier("yearInReview.story.credits.film.\(index)")
                    .yearInReviewFootprint(.creditFilm(index))
                }
            }
            if credits.pages > 1 { pageControls }
        }
    }

    private var pageControls: some View {
        let buttons = layout.vertical
            ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))
        return buttons {
            if credits.page > 0 {
                YearInReviewStoryIconView(symbol: "chevron.backward", label: "Vorherige Filme dieser Person",
                                          id: "credits.previous", outlined: true) {
                    selectPage(credits.page - 1)
                }
                .yearInReviewFootprint(.storyPagePrevious)
            }
            Text(verbatim: "Seite \(credits.page + 1) von \(credits.pages)")
                .font(YearInReviewStoryStyle.mono)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("yearInReview.story.credits.position")
                .yearInReviewFootprint(.storyPagePosition)
            if credits.page + 1 < credits.pages {
                YearInReviewStoryIconView(symbol: "chevron.forward", label: "Weitere Filme dieser Person",
                                          id: "credits.next", outlined: true) {
                    selectPage(credits.page + 1)
                }
                .yearInReviewFootprint(.storyPageNext)
            }
        }
    }
}
