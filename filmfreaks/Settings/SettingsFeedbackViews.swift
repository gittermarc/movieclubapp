internal import SwiftUI

struct SettingsEmptySearch: View {
    @MovieDetailTheme private var theme

    var body: some View {
        ContentUnavailableView {
            Label("Keine Einstellung gefunden", systemImage: "magnifyingglass")
                .foregroundStyle(theme.text)
        } description: {
            Text("Versuche zum Beispiel Darstellung, Empfehlungen, Streaming, Sync oder Cache.")
                .foregroundStyle(theme.metadata)
        }
        .accessibilityIdentifier("settings.search.empty")
    }
}

struct SettingsToastView: View {
    let message: String
    @MovieDetailTheme private var theme
    @MovieDetailAccessibility private var accessibility

    private var surface: AnyShapeStyle {
        if let palette = theme.palette { return AnyShapeStyle(palette.card) }
        if accessibility.reduceTransparency || accessibility.increasedContrast {
            return AnyShapeStyle(Color(.secondarySystemBackground))
        }
        return AnyShapeStyle(.ultraThinMaterial)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        VStack {
            Spacer()
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(theme.palette?.accent ?? .primary)
                Text(message)
                    .font(.callout)
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(surface, in: shape)
            .overlay {
                if let palette = theme.palette {
                    shape.strokeBorder(palette.controlOutline, lineWidth: accessibility.increasedContrast ? 2 : 1)
                        .accessibilityHidden(true)
                }
            }
            .shadow(radius: 8)
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(message)
        }
        .allowsHitTesting(false)
    }
}
