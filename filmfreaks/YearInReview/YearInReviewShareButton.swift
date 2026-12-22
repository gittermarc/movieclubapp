import Foundation
internal import SwiftUI

struct YearInReviewShareButton: View {
    let ticket: YearInReviewShareTicket
    @ObservedObject var session: YearInReviewShareSession
    @State private var source = YearInReviewShareSourceRef()
    @Environment(\.yearInReviewShareRoute) private var route
    @Environment(\.yearInReviewSharePresenter) private var presenter
    @Environment(\.appRatingHandoff) private var handoff
    @EnvironmentObject private var displaySettings: DisplaySettings
    @AccessibilityFocusState private var focusFailure: Bool
    @MovieDetailTheme private var theme

    var body: some View {
        if let presenter, let handoff, let route {
            VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
                Text("Du teilst nur das angezeigte Bild. Bereits übergebene Kopien lassen sich nicht zurückholen.")
                    .font(.subheadline)
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                YearInReviewPreviewButton(label: "Karte teilen", id: "share") {
                    guard !session.busy else { return }
                    let anchor = YearInReviewShareAnchor.capture(
                        source.view, route: route, session: session, handoff: handoff
                    )
                    session.start(ticket, anchor: anchor, handoff: handoff, presenter: presenter)
                }
                .background(YearInReviewShareBackground(source: source).accessibilityHidden(true))
                .accessibilityHint("Öffnet die Freigabe für diese PNG-Karte.")
                .disabled(session.busy)
                if session.failed {
                    Text("Die Karte konnte nicht geteilt werden. Bitte versuche es erneut.")
                        .font(.body.weight(.medium))
                        .foregroundStyle(theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("yearInReview.card.shareError")
                        .yearInReviewFootprint(.shareError)
                        .accessibilityFocused($focusFailure)
                        .onAppear { focusFailure = true }
                }
                #if DEBUG && targetEnvironment(simulator)
                if session.locallyChecked {
                    Text("PNG lokal geprüft")
                        .accessibilityIdentifier("yearInReview.card.localReceipt")
                }
                #endif
            }
        }
    }
}
