import Foundation
internal import SwiftUI

/// The presenter receives only equally ranked examples. No numbering or
/// prominent first slot implies an order between the displayed winners.
struct YearInReviewClubResults: View {
    let club: YearInReviewClubScenes
    let layout: YearInReviewClubLayout
    let display: YearInReviewPosterDisplay

    var body: some View {
        VStack(spacing: 22) {
            switch layout.page.scene {
            case .quiz:
                ForEach(Array(club.disputes.enumerated()), id: \.element.film.id) { index, item in
                    let card = YearInReviewDisputeView(dispute: item, layout: layout, display: display)
                    layout.article(card, at: index, label: card.label)
                }
            case .genres:
                ForEach(Array(club.genres.enumerated()), id: \.element.id) { index, item in
                    let card = YearInReviewGenreView(genre: item, layout: layout, display: display)
                    layout.article(card, at: index, label: card.label)
                }
            case .award:
                ForEach(Array(club.awards.enumerated()), id: \.element.film.id) { index, item in
                    let card = YearInReviewAwardView(award: item, layout: layout, display: display)
                    layout.article(card, at: index, label: card.label)
                }
            default:
                EmptyView()
            }
        }
    }
}

extension YearInReviewClubLayout {
    func article<Content: View>(_ card: Content, at index: Int, label: String) -> some View {
        card
            .frame(maxWidth: .infinity)
            .fixedSize(horizontal: false, vertical: true)
            .contentShape(Rectangle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: label))
            .accessibilityIdentifier("yearInReview.story.\(page.scene.rawValue).result.\(index)")
            .yearInReviewFootprint(.storyResult(index))
    }
}
