internal import SwiftUI
internal import UIKit

struct AppearancePreviewCard: View {
    @EnvironmentObject private var display: DisplaySettings
    private var reader = AppearancePaletteReader()

    var body: some View {
        let palette = reader.palette(for: display)
        let metrics = display.metrics
        let shape = RoundedRectangle(cornerRadius: display.cardCornerRadius, style: .continuous)
        VStack(alignment: .leading, spacing: metrics.cardInnerSpacing + 4) {
            ViewThatFits(in: .horizontal) {
                HStack { heading(palette) }.fixedSize()
                VStack(alignment: .leading, spacing: 6) { heading(palette) }
            }
            .accessibilityElement(children: .combine)

            AppearancePreviewRow(palette: palette, compact: false)
            if display.cardStyle == .plain {
                Rectangle().fill(palette.separator).frame(height: 1).accessibilityHidden(true)
            }
            AppearancePreviewRow(palette: palette, compact: true)

            Text(display.showRatings
                 ? "Beispielwerte für den Durchschnitt „\(display.ratingDisplayMode.label)“."
                 : "In der Liste sind Bewertungen ausgeblendet.")
                .font(.footnote)
                .foregroundStyle(palette.metadata)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("appearance.preview.ratingMode")
        }
        .fontDesign(display.preferredFontDesign)
        .foregroundStyle(palette.text)
        .padding(metrics.cardPadding + 2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.canvasColor(standard: Color(.secondarySystemBackground)), in: shape)
        .overlay {
            shape.strokeBorder(palette.accessibility.increasedContrast ? palette.controlOutline : palette.decorativeLine,
                               lineWidth: palette.accessibility.increasedContrast ? 2 : 1)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder private func heading(_ palette: AppearancePalette) -> some View {
        Label("Filmliste", systemImage: "film")
            .font(.headline)
        Text("Live")
            .font(.caption.bold())
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .foregroundStyle(palette.primaryAction == nil ? palette.text : palette.accent)
            .background(palette.softAccent, in: RoundedRectangle(cornerRadius: display.pillCornerRadius))
    }
}
