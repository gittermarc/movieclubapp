import CoreGraphics
internal import SwiftUI

struct YearInReviewAwardView: View {
    let award: YearInReviewAward
    let layout: YearInReviewClubLayout
    let display: YearInReviewPosterDisplay

    private var solo: Bool { layout.page.club?.awardCount == 1 }
    private var film: YearInReviewPosterFilm { award.film }
    private var line: String { "Drei Stimmen. Dreimal die 9." }

    private var votes: String {
        let kind = award.rating.source == .fazit ? "Fazitstimmen" : "Kriterienwerte"
        return "\(award.rating.voteCount) \(kind)"
    }

    private var date: String {
        "\(film.day). \(YearInReviewViewText.month(film.month)) \(layout.page.year)"
    }

    var label: String {
        let score = YearInReviewViewText.number(award.rating.value)
        let special = award.threeNines ? " " + line : ""
        return "\(film.title). \(score) von 10. \(votes).\(special) \(date)"
    }

    var body: some View {
        VStack(spacing: 7) {
            if !solo {
                YearInReviewPosterView(film: film, image: display.image(for: film),
                                      width: layout.posterWidth, position: 4)
                    .shadow(color: .black.opacity(0.55), radius: 8, y: 6)
                YearInReviewLaurel(score: award.rating.value, layout: layout)
            }
            YearInReviewClubTitle(text: film.title, layout: layout, solo: solo)
            if award.threeNines {
                Text(verbatim: line).font(YearInReviewStoryStyle.label)
            }
            Text(verbatim: votes).font(YearInReviewStoryStyle.copy)
            Text(verbatim: date)
                .font(YearInReviewStoryStyle.mono)
                .tracking(0.8)
                .textCase(.uppercase)
                .padding(.top, 5)
        }
    }
}

/// The portrait behind the stage and the local fallback share one aperture.
/// A cache hit must not move the wreath or anything below it. A question
/// uses only the aperture. No rating is passed to the unanswered view.
struct YearInReviewAwardStage: View {
    let layout: YearInReviewClubLayout
    let film: YearInReviewPosterFilm
    let score: Double?
    let display: YearInReviewPosterDisplay
    @MovieDetailAccessibility private var accessibility

    private var inline: Bool {
        accessibility.increasedContrast || accessibility.reduceTransparency ||
        layout.size.textSize > .large || layout.size.width < 320
    }

    var body: some View {
        let image = display.image(for: film)
        let memory = layout.page.scene == .memory
        let fade = memory ? YearInReviewClubInk.plum : YearInReviewClubInk.petrol
        VStack(spacing: 6) {
            ZStack {
                Color.clear
                if inline || image == nil {
                    YearInReviewPosterView(film: film, image: image,
                                          width: layout.prizeHeight / 1.5, position: memory ? 1 : 4)
                        .shadow(color: .black.opacity(0.6), radius: 10, y: 6)
                }
            }
            .frame(height: layout.prizeHeight)
            if let score { YearInReviewLaurel(score: score, layout: layout) }
        }
        .background(alignment: .top) {
            // The score can sit high on the image when a long title pushes
            // the rest of the page down. Anchor its fade to the real aperture.
            if !inline, image != nil {
                LinearGradient(stops: [
                    .init(color: .clear, location: 0),
                    .init(color: fade, location: 0.13),
                    .init(color: fade, location: 0.85),
                    .init(color: .clear, location: 1)
                ], startPoint: .top, endPoint: .bottom)
                .frame(width: layout.size.width, height: layout.size.width * 1.4)
                .offset(y: layout.prizeHeight - layout.size.width * 0.19)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
    }
}

struct YearInReviewLaurel: View {
    let score: Double
    let layout: YearInReviewClubLayout

    var body: some View {
        let value = YearInReviewViewText.number(score)
        let size = max(31, min(58, layout.size.artWidth * 0.145))
        VStack(spacing: 3) {
            HStack(spacing: 5) {
                branch("laurel.leading", scale: size)
                if layout.size.textSize.isAccessibilitySize {
                    Image(systemName: "star.fill").accessibilityHidden(true)
                } else if value.count > 4 {
                    Text(verbatim: value + " von 10")
                        .font(.custom("DMSans-Bold", size: 23, relativeTo: .title3))
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text(verbatim: value).font(.custom("BebasNeue-Regular", fixedSize: size))
                        Text("/10").font(.custom("BebasNeue-Regular", fixedSize: size * 0.47))
                    }
                }
                branch("laurel.trailing", scale: size)
            }
            if layout.size.textSize.isAccessibilitySize {
                Text(verbatim: value + " von 10")
                    .font(.custom("DMSans-Bold", size: 23, relativeTo: .title3))
            }
        }
        .monospacedDigit()
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 4)
        .foregroundStyle(layout.page.perspective == .personal ? YearInReviewStoryStyle.mint : YearInReviewClubInk.gold)
        .shadow(color: .black.opacity(0.65), radius: 4, y: 2)
    }

    private func branch(_ symbol: String, scale: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: scale * 0.9))
            .foregroundStyle(YearInReviewClubInk.gold)
            .accessibilityHidden(true)
    }
}
