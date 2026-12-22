internal import SwiftUI
internal import UIKit

extension View {
    func collectionExportRole(_ id: String) -> some View {
        accessibilityIdentifier(id)
            .collectionExportFootprint(id)
    }
}

/// Apply only to the reading column and the two preflight states. The native
/// file exporter stays attached outside this modifier for the whole opening.
struct CollectionExportSurface: ViewModifier {
    func body(content: Content) -> some View {
        content
            .modifier(ExportReadingColumn())
            .modifier(MovieDetailAppearance())
    }

    private struct ExportReadingColumn: ViewModifier {
        @MovieDetailTheme private var theme

        func body(content: Content) -> some View {
            content
                .foregroundStyle(theme.text, theme.metadata)
                .lineLimit(nil)
                .background((theme.palette?.canvas ?? Color(uiColor: .systemGroupedBackground)).ignoresSafeArea())
                .modifier(MovieDetailBar())
        }
    }
}

struct CollectionExportDivider: View {
    @MovieDetailTheme private var theme

    var body: some View {
        Divider().overlay {
            if let palette = theme.palette {
                palette.separator.accessibilityHidden(true).allowsHitTesting(false)
            }
        }
    }
}

/// Keep system panels opaque, including the increased-contrast outline.
struct CollectionExportPanel<Content: View>: View {
    @EnvironmentObject private var display: DisplaySettings
    @MovieDetailAccessibility private var accessibility
    @MovieDetailTheme private var theme
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: display.cardCornerRadius, style: .continuous)
        VStack(alignment: .leading, spacing: display.metrics.rowPadding) {
            Text(verbatim: title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(display.metrics.cardPadding + 4)
        .modifier(MovieDetailSurface(standard: Color(uiColor: .secondarySystemGroupedBackground),
                                     radius: display.cardCornerRadius))
        .overlay {
            if theme.palette == nil && accessibility.increasedContrast {
                shape.strokeBorder(Color.primary, lineWidth: 2)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}

struct CollectionExportAction: View {
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.isEnabled) private var enabled
    var appearance = AppearancePaletteReader()
    let title: String
    let id: String
    var emphasized = false
    let perform: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: display.pillCornerRadius, style: .continuous)
        let palette = appearance.customPalette(for: display)
        let pair = palette?.actionColors(emphasized ? .primary : .secondary, enabled: enabled)
        let standardInk = emphasized ? Color(uiColor: .systemBackground) : Color.primary
        let standardFill = emphasized ? Color.primary : Color.clear
        Button(action: perform) {
            Text(verbatim: title)
                .font(.body.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.center)
                .padding(display.metrics.rowPadding)
                .frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(pair?.foreground ?? standardInk)
                .background(pair?.fill ?? standardFill, in: shape)
                .overlay {
                    shape.strokeBorder(palette?.controlOutline ?? .primary, style: StrokeStyle(
                        lineWidth: palette?.accessibility.increasedContrast == true ? 2 : 1.5,
                        dash: enabled || palette?.shellSurface == nil ? [] : [4, 3]
                    ))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .collectionExportRole(id)
    }
}
