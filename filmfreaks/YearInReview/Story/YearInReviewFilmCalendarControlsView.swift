import Foundation
internal import SwiftUI

struct YearInReviewFilmCalendarControlsView: View {
    let reel: YearInReviewReel
    let style: YearInReviewStoryStyle
    let size: YearInReviewStorySize
    let send: (YearInReviewStoryAction) -> Void
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        VStack(spacing: 12) {
            films
            if reel.pageCount > 1 { pages }
            if reel.months.count > 1 { months }
        }
        .frame(width: size.artWidth)
    }

    private var films: some View {
        VStack(spacing: 5) {
            ForEach(Array(reel.films.enumerated()), id: \.element.id) { index, film in
                let date = "\(film.day). " + YearInReviewViewText.month(film.month)
                Text(verbatim: "\(date) · \(film.title)")
                    .font(YearInReviewStoryStyle.copy)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("yearInReview.story.calendar.film.\(index)")
                    .yearInReviewFootprint(.storyFilm(index))
            }
        }
    }

    private var pages: some View {
        let layout = size.textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            if reel.pageIndex > 0 {
                YearInReviewStoryIconView(symbol: "chevron.backward", label: "Vorherige Filme in diesem Monat",
                                          id: "page.previous", outlined: true) {
                    send(.selectFilmPage(reel.pageIndex - 1, token: reel.token))
                }
                .yearInReviewFootprint(.storyPagePrevious)
            }
            Text(verbatim: "Seite \(reel.pageIndex + 1) von \(reel.pageCount)")
                .font(YearInReviewStoryStyle.mono)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("yearInReview.story.page.position")
                .yearInReviewFootprint(.storyPagePosition)
            if reel.pageIndex + 1 < reel.pageCount {
                YearInReviewStoryIconView(symbol: "chevron.forward", label: "Weitere Filme in diesem Monat",
                                          id: "page.next", outlined: true) {
                    send(.selectFilmPage(reel.pageIndex + 1, token: reel.token))
                }
                .yearInReviewFootprint(.storyPageNext)
            }
        }
    }

    private var months: some View {
        let columns = size.textSize.isAccessibilitySize ? 1 : (size.stacksControls ? 2 : 3)
        let rows = (reel.months.count + columns - 1) / columns
        return VStack(spacing: 5) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 5) {
                    ForEach(Array(reel.months.dropFirst(row * columns).prefix(columns)), id: \.self) { month in
                        monthButton(month)
                    }
                }
            }
        }
        .padding(4)
        .background(YearInReviewStoryStyle.midnight, in: RoundedRectangle(cornerRadius: 24))
    }

    private func monthButton(_ month: Int) -> some View {
        let selected = reel.month == month
        let shape = RoundedRectangle(cornerRadius: 21, style: .continuous)
        let name = YearInReviewViewText.month(month)
        return Button {
            send(.selectMonth(month, token: reel.token))
        } label: {
            Text(verbatim: name)
                .font(.custom("DMSans-Bold", size: 14, relativeTo: .subheadline))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
                .padding(.vertical, 6)
                .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(selected ? YearInReviewStoryStyle.midnight : YearInReviewStoryStyle.cream)
                .background(selected ? YearInReviewStoryStyle.cream : Color.clear, in: shape)
                .overlay {
                    if accessibility.increasedContrast && !selected {
                        shape.strokeBorder(YearInReviewStoryStyle.cream, lineWidth: 1.5)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: name))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("yearInReview.story.month.\(month)")
        .yearInReviewFootprint(.storyMonth(month))
    }
}
