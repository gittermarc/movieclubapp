import CoreGraphics
import Foundation
internal import SwiftUI

struct YearInReviewGenreView: View {
    let genre: YearInReviewGenreScene
    let layout: YearInReviewClubLayout
    let display: YearInReviewPosterDisplay
    @MovieDetailAccessibility private var accessibility

    private var frequency: String {
        let all = layout.page.filmCount
        return "\(genre.filmCount) von \(all) " + (all == 1 ? "Film" : "Filmen")
    }

    private var films: String {
        let titles = genre.films.map(\.title).joined(separator: ", ")
        return genre.filmCount > genre.films.count ? "Zum Beispiel " + titles : titles
    }

    var label: String { "\(genre.name). \(frequency). \(films)" }

    var body: some View {
        VStack(spacing: 8) {
            collage
            YearInReviewClubTitle(text: genre.name, layout: layout, solo: layout.page.club?.genreCount == 1)
            Text(verbatim: frequency)
                .font(.custom("DMSans-Bold", size: 21, relativeTo: .title3))
                .foregroundStyle(YearInReviewClubInk.mint)
            Text(verbatim: films)
                .font(YearInReviewStoryStyle.copy)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var collage: some View {
        let width = layout.posterWidth
        let straight = accessibility.increasedContrast || accessibility.reduceMotion
        return HStack(spacing: width * 0.044) {
            ForEach(Array(genre.films.enumerated()), id: \.element.id) { index, film in
                let offset = CGFloat(index) - CGFloat(genre.films.count - 1) * 0.5
                YearInReviewPosterView(film: film, image: display.image(for: film), width: width,
                                      position: index)
                    .shadow(color: .black.opacity(0.55), radius: 7, y: 5)
                    .rotationEffect(.degrees(straight ? 0 : Double(offset) * 4))
                    .offset(y: straight ? 0 : offset * width * 0.115)
            }
        }
        .frame(height: width * 1.87)
        .accessibilityHidden(true)
    }
}
