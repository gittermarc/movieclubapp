import CoreGraphics
internal import SwiftUI

struct YearInReviewMemoryResult: View {
    let item: YearInReviewMemoryGap
    let layout: YearInReviewClubLayout
    let display: YearInReviewPosterDisplay

    private var solo: Bool { layout.page.personal?.gapCount == 1 }
    private var gap: YearInReviewPersonalGap { item.gap }
    private var mine: String { YearInReviewViewText.number(gap.value) }
    private var other: String { YearInReviewViewText.number(gap.otherAverage) }
    private var source: String { item.source == .criteria ? "aus deinen Kriterien" : "Fazit" }
    private var date: String { layout.viewingDate(item.film) }
    private var basis: String {
        gap.otherCount == 1 ? "1 andere Bewertung" : "Ø aus \(gap.otherCount) anderen Bewertungen"
    }

    // Distinct scores can render identically at three decimal places. Always
    // state the raw direction and disclose rounding if the digits coincide.
    private var distance: String {
        let sentence = YearInReviewPersonalText.gap(gap)
        return mine == other ? sentence + " · Noten gerundet" : sentence
    }

    var label: String {
        let reference = gap.otherCount == 1
            ? "Eine andere Bewertung mit \(other) von 10."
            : "Durchschnitt der anderen \(other) von 10 aus \(gap.otherCount) Bewertungen."
        return "\(item.film.title). Deine Note \(mine) von 10 (\(source)). \(reference) \(distance). \(date)"
    }

    var body: some View {
        VStack(spacing: 11) {
            if !solo {
                YearInReviewPosterView(film: item.film, image: display.image(for: item.film),
                                      width: layout.posterWidth, position: 1)
                    .shadow(color: .black.opacity(0.55), radius: 8, y: 6)
            }
            title
            YearInReviewSplitScreen(left: mine, leftLabel: "Deine Note (\(source))",
                                    right: other, rightLabel: basis, size: layout.size)
            Text(verbatim: distance).font(YearInReviewStoryStyle.label)
            Text(verbatim: date).font(YearInReviewStoryStyle.mono)
        }
    }

    @ViewBuilder private var title: some View {
        if solo && item.film.title.count <= 12 && !layout.size.textSize.isAccessibilitySize {
            Text(verbatim: item.film.title)
                .font(.custom("BebasNeue-Regular", size: layout.displaySize * 1.3, relativeTo: .largeTitle))
                .tracking(1.6)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            YearInReviewClubTitle(text: item.film.title, layout: layout, solo: solo)
        }
    }
}
