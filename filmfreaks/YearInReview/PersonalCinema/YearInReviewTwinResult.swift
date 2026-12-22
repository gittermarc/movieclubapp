internal import SwiftUI

struct YearInReviewTwinResult: View {
    let item: YearInReviewTwin
    let layout: YearInReviewClubLayout

    private var name: String { item.name ?? "Clubmitglied" }
    private var count: String { String(item.peer.sharedFilmCount) }
    private var tiny: Bool {
        item.peer.averageDifference > 0 && YearInReviewViewText.number(item.peer.averageDifference) == "0"
    }
    private var points: String { YearInReviewViewText.number(item.peer.averageDifference) }
    private var unit: String { points == "1" ? "Punkt" : "Punkte" }

    var label: String {
        let distance = tiny ? "weniger als 0,001" : points
        return "\(name). \(count) gemeinsam benotete Filme. Mittlerer Abstand \(distance) \(unit)."
    }

    var body: some View {
        VStack(spacing: 16) {
            YearInReviewClubTitle(text: name, layout: layout, solo: layout.page.personal?.twinCount == 1)
            YearInReviewSplitScreen(left: count, leftLabel: "Gemeinsam benotete Filme",
                                    right: tiny ? "< 0,001" : points,
                                    rightLabel: "Mittlerer Abstand in Punkten", size: layout.size)
        }
    }
}
