import CoreGraphics
import Foundation
internal import SwiftUI

/// Only the film itself is tilted. Its unabridged titles, dates and
/// controls stay outside the transformation and keep their reading order.
struct YearInReviewFilmStripView: View {
    let page: YearInReviewStoryPage
    let month: Int
    let layout: YearInReviewPosterLayout
    let gallery: YearInReviewPosterGallery
    let style: YearInReviewStoryStyle
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        let billing = YearInReviewStoryBilling(page: page)
        VStack(spacing: 6) {
            Text(verbatim: billing.monthHeading)
                .tracking(0.9)
                .textCase(.uppercase)
                .font(YearInReviewStoryStyle.mono)
                .foregroundStyle(style.accent)
            monthName
            strip
                .rotationEffect(.degrees(accessibility.increasedContrast ? 0 : -3.2))
                .padding(.vertical, 3 + layout.width * 0.035)
            Text(verbatim: billing.monthFilms)
                .font(.custom("DMSans-Bold", size: 20, relativeTo: .title3))
        }
    }

    private var monthName: some View {
        let name = YearInReviewViewText.month(month).uppercased()
        let length = max(3.45, CGFloat(name.count + 1) * 0.45)
        let pointSize = max(1, min(118, layout.width / length))
        return HStack(spacing: 2) {
            Text(verbatim: name)
            Text(verbatim: ".").foregroundStyle(style.accent)
        }
        .font(.custom("BebasNeue-Regular", fixedSize: pointSize))
        .fixedSize()
        .frame(height: pointSize * 1.03)
        .offset(y: pointSize * 0.03)
    }

    private var strip: some View {
        VStack(spacing: 7) {
            perforations
            HStack(spacing: 6) {
                ForEach(Array(gallery.films.enumerated()), id: \.element.id) { index, film in
                    VStack(spacing: 5) {
                        YearInReviewPosterView(film: film, image: gallery.images[index],
                                              width: layout.stripWidth, position: index)
                        Text(verbatim: shortDate(film))
                            .font(.custom("DMMono-Regular", fixedSize: min(12, layout.stripWidth * 0.135)))
                    }
                    .frame(width: layout.stripWidth)
                }
            }
            perforations
        }
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity)
        .background { Color.black.padding(.horizontal, -48) }
        .accessibilityHidden(true)
    }

    private func shortDate(_ film: YearInReviewPosterFilm) -> String {
        let name = YearInReviewViewText.month(film.month).uppercased()
        let short = name.count > 5 ? String(name.prefix(3)) + "." : name
        return "\(film.day). \(short)"
    }

    private var perforations: some View {
        HStack(spacing: 8) {
            ForEach(0..<24, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 1.25)
                    .fill(YearInReviewStoryStyle.cream)
                    .frame(height: 5)
            }
        }
        .padding(.horizontal, -48)
    }
}
