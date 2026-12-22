import Foundation
internal import SwiftUI

struct MovieNightPollDecisionBar: View {
    @ObservedObject var model: MovieNightPollFinalizationModel
    let reviewID: UUID?
    let busy: Bool
    let contextIsCurrent: Bool
    let review: () -> Void
    let submit: (UUID) -> Void
    let close: () -> Void
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Group {
            if model.isComplete {
                action("Fertig", enabled: !busy, id: "confirm", perform: close)
            } else if let reviewID {
                action(model.isResuming ? "Übernahme fortsetzen" : "Diesen Termin festlegen",
                    enabled: allowed, id: "submit") { submit(reviewID) }
            } else {
                action(model.isResuming ? "Übernahme prüfen und fortsetzen" : "Termin prüfen",
                    enabled: allowed, id: "confirm", perform: review)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
        .appSectionReadableWidth(maximum: 760).movieNightBarSurface()
    }

    private var allowed: Bool { !busy && contextIsCurrent && model.canConfirm }

    private func action(_ title: String, enabled: Bool, id: String,
                        perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            VStack(spacing: 4) {
                if busy { ProgressView().accessibilityHidden(true) }
                Text(title).font(textSize.isAccessibilitySize ? .body.bold() : .headline)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .appearancePrimaryAction(display)
        .disabled(!enabled)
        .accessibilityIdentifier("movieNight.poll.finalize." + id)
    }
}
