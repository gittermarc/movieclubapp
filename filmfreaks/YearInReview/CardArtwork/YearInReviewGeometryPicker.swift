import CoreGraphics
import Foundation
internal import SwiftUI

/// The miniature frames describe proportions only. Choosing a frame never
/// requests poster pixels or builds a second preview.
struct YearInReviewGeometryPicker: View {
    let selection: YearInReviewCardGeometry
    let choose: (YearInReviewCardGeometry) -> Void
    @Environment(\.dynamicTypeSize) private var size
    @MovieDetailTheme private var theme
    @EnvironmentObject private var display: DisplaySettings

    var body: some View {
        StatsDashboardCard(title: "Bildformat") {
            let layout = size >= .xxLarge
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
            layout {
                choice(.card)
                choice(.story)
            }
        }
    }

    private func choice(_ geometry: YearInReviewCardGeometry) -> some View {
        let selected = selection == geometry
        let palette = theme.palette
        let pair = selected ? palette?.selection : palette.map { AppearanceColorPair(fill: $0.inset, foreground: $0.text) }
        let edge = palette?.controlOutline ?? (selected ? Color.primary : Color.secondary)
        let shape = RoundedRectangle(cornerRadius: palette == nil ? 12 : display.cardCornerRadius)
        return Button {
            choose(geometry)
        } label: {
            VStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 4)
                    .strokeBorder(lineWidth: selected ? 2.5 : 1.5)
                    .frame(width: 40 * geometry.aspectRatio, height: 40)
                    .overlay {
                        if selected {
                            Image(systemName: "checkmark").font(.system(size: 12, weight: .bold))
                        }
                    }
                    .accessibilityHidden(true)
                Text(verbatim: geometry.label)
                    .font(.body.weight(selected ? .bold : .regular))
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(pair?.foreground ?? .primary)
            .background(pair?.fill ?? Color.accentColor.opacity(selected ? 0.14 : 0), in: shape)
            .overlay {
                shape.strokeBorder(edge, lineWidth: selected || palette?.accessibility.increasedContrast == true ? 2 : 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: geometry.label))
        .accessibilityHint(Text(verbatim: "\(geometry.width) mal \(geometry.height) Pixel"))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("yearInReview.card.geometry." + geometry.rawValue)
        .yearInReviewFootprint(.geometryChoice(geometry.rawValue))
    }
}
