import Foundation
internal import SwiftUI

struct YearInReviewPersonalResults: View {
    let personal: YearInReviewPersonalScenes
    let layout: YearInReviewClubLayout
    let display: YearInReviewPosterDisplay

    var body: some View {
        VStack(spacing: 22) {
            switch layout.page.scene {
            case .memory:
                ForEach(Array(personal.gaps.enumerated()), id: \.element.film.id) { index, item in
                    let card = YearInReviewMemoryResult(item: item, layout: layout, display: display)
                    layout.article(card, at: index, label: card.label)
                }
            case .twin:
                ForEach(Array(personal.twins.enumerated()), id: \.element.peer.memberID) { index, item in
                    let card = YearInReviewTwinResult(item: item, layout: layout)
                    layout.article(card, at: index, label: card.label)
                }
            case .personalAward:
                ForEach(Array(personal.awards.enumerated()), id: \.element.film.id) { index, item in
                    let card = YearInReviewPersonalPrize(item: item, layout: layout, display: display)
                    layout.article(card, at: index, label: card.label)
                }
            default:
                EmptyView()
            }
        }
    }
}

private struct YearInReviewPersonalPrize: View {
    let item: YearInReviewPersonalAward
    let layout: YearInReviewClubLayout
    let display: YearInReviewPosterDisplay

    private var solo: Bool { layout.page.personal?.awardCount == 1 }
    private var source: String { item.score.source == .criteria ? "aus deinen Kriterien" : "Fazit" }
    private var date: String { layout.viewingDate(item.film) }

    var label: String {
        let value = YearInReviewPersonalText.score(item.score.value)
        return "\(item.film.title). \(value) (\(source)). \(date)"
    }

    var body: some View {
        VStack(spacing: 7) {
            if !solo {
                YearInReviewPosterView(film: item.film, image: display.image(for: item.film),
                                      width: layout.posterWidth, position: 4)
                    .shadow(color: .black.opacity(0.55), radius: 8, y: 6)
                YearInReviewLaurel(score: item.score.value, layout: layout)
            }
            YearInReviewClubTitle(text: item.film.title, layout: layout, solo: solo)
            Text(verbatim: item.score.source == .criteria ? "Note aus deinen Kriterien" : "Dein Fazit")
                .font(YearInReviewStoryStyle.label)
            Text(verbatim: date)
                .font(YearInReviewStoryStyle.mono)
                .tracking(0.8)
                .textCase(.uppercase)
                .padding(.top, 5)
        }
    }
}
