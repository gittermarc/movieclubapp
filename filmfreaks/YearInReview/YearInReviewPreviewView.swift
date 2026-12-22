import CoreGraphics
import Foundation
internal import SwiftUI

struct YearInReviewPreviewView: View {
    let result: YearInReviewPreview
    let onEdit: () -> Void
    @AccessibilityFocusState private var atHeading: Bool
    @MovieDetailTheme private var theme

    var body: some View {
        Text("Bildvorschau")
            .font(.title2.bold())
            .foregroundStyle(theme.text)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("yearInReview.card.ready")
            .accessibilityFocused($atHeading)
            .onAppear { atHeading = true }

        Text(verbatim: result.geometry.label)
            .font(.headline)
            .foregroundStyle(theme.text)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("yearInReview.card.geometry.ready")
            .yearInReviewFootprint(.previewGeometry)

        Text(verbatim: result.hasCover ? "Motiv mit Filmcover" : "Motiv mit Kinosaal")
            .font(.subheadline.weight(.medium))
            .foregroundStyle(theme.metadata)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("yearInReview.card.motif")
            .yearInReviewFootprint(.previewMotif)

        // Paint only the retained decode. The complete readback is the sole
        // accessible card. No second layout, PNG encoder or image control.
        Canvas(opaque: true) { [result] context, size in
            let image = Image(decorative: result.image, scale: 1, orientation: .up).interpolation(.high)
            context.draw(image, in: CGRect(origin: .zero, size: size))
        }
        .aspectRatio(result.geometry.aspectRatio, contentMode: .fit)
        .yearInReviewFootprint(.image)
        .frame(maxWidth: 540)
        .frame(maxWidth: .infinity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)

        YearInReviewPreviewButton(label: "Auswahl ändern", id: "edit", action: onEdit)
            .accessibilityHint("Verwirft das Bild und behält deine Auswahl.")
    }
}

struct YearInReviewPreviewAction: View {
    let controls: YearInReviewPreviewControls
    let removeTitle: () -> Void
    @AccessibilityFocusState private var atError: Bool
    @MovieDetailTheme private var theme

    var body: some View {
        switch controls.state {
        case .idle:
            YearInReviewPreviewButton(label: "Vorschau erstellen", id: "preview", action: controls.generate)
        case .rendering:
            Text("Die Karte wird erstellt.")
                .foregroundStyle(theme.text)
            YearInReviewPreviewButton(label: "Erstellen abbrechen", id: "cancel", action: controls.discard)
        case .failed(let reason):
            Text(verbatim: explanation(reason))
                .font(.body.weight(.medium))
                .foregroundStyle(theme.text)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("yearInReview.card.error")
                .yearInReviewFootprint(.previewError)
                .accessibilityFocused($atError)
                .onAppear { atError = true }
            if reason == .titleTooLong {
                YearInReviewPreviewButton(label: "Titel abwählen", id: "removeTitle", action: removeTitle)
            }
            if reason == .coverUnavailable, let cover = controls.cover, !cover.available {
                YearInReviewPreviewButton(label: "Kinosaal wählen", id: "cinema") { cover.set(false) }
            } else {
                YearInReviewPreviewButton(label: "Erneut versuchen", id: "preview", action: controls.generate)
            }
        case .ready:
            EmptyView()
        }
    }

    private func explanation(_ reason: YearInReviewPreviewError) -> String {
        switch reason {
        case .titleTooLong:
            return "Der Titel lässt sich nicht vollständig und lesbar darstellen. Du kannst ihn abwählen oder mit weniger Highlights erneut versuchen."
        case .coverUnavailable:
            return "Das Filmcover ist für diese Karte nicht verfügbar. Schalte „Filmcover hinzufügen“ aus, um den Kinosaal mit deinem gewählten Titel zu verwenden."
        case .unavailable:
            return "Die Vorschau konnte nicht erstellt werden. Deine Auswahl bleibt erhalten."
        }
    }
}

struct YearInReviewPreviewButton: View {
    let label: String
    let id: String
    let action: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility
    @MovieDetailTheme private var theme

    var body: some View {
        Button(action: action) {
            Text(verbatim: label)
                .font(.headline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .appearanceSecondaryAction()
        .tint(theme.palette?.accent ?? (accessibility.increasedContrast ? Color.primary : Color.accentColor))
        .overlay {
            if theme.palette == nil && accessibility.increasedContrast {
                RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
                    .strokeBorder(Color.primary, lineWidth: 2)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
        }
        .accessibilityIdentifier("yearInReview.card.\(id)")
        .yearInReviewFootprint(.previewAction(id))
    }
}
