import Foundation
internal import SwiftUI

struct YearInReviewCardEntry: View {
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            Label("Karte zusammenstellen", systemImage: "rectangle.stack")
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .appearanceSecondaryAction()
        .accessibilityLabel("Karte zusammenstellen")
        .accessibilityHint("Wähle die Highlights und prüfe den vollständigen Kartentext.")
        .accessibilityIdentifier("yearInReview.card.open")
        .yearInReviewFootprint(.openCard)
    }
}
