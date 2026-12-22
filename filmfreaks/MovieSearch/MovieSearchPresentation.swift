internal import SwiftUI

struct MovieSearchSurface: ViewModifier {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility
    var reader = AppearancePaletteReader()

    func body(content: Content) -> some View {
        let surface = reader.customPalette(for: displaySettings)?.shellSurface
        let colors = MovieSearchColors(palette: surface)
        let shape = RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius, style: .continuous)
        let plain = displaySettings.cardStyle == .plain
        content
            .padding(displaySettings.metrics.cardPadding)
            .background(colors.surface(displaySettings.cardStyle), in: shape)
            .overlay {
                if accessibility.increasedContrast {
                    shape.strokeBorder(surface?.controlOutline ?? .primary, lineWidth: 1.5)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                } else if let surface, !plain {
                    shape.strokeBorder(surface.decorativeLine, lineWidth: 1)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .overlay(alignment: .bottom) {
                if let surface, plain, !accessibility.increasedContrast {
                    Rectangle().fill(surface.separator).frame(height: 1)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .fontDesign(displaySettings.preferredFontDesign)
    }
}

struct MovieSearchLoadingIndicator: View {
    let title: String
    @MovieSearchTheme private var theme
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        Group {
            if accessibility.reduceMotion {
                Image(systemName: "hourglass").foregroundStyle(theme.action)
            } else {
                ProgressView().tint(theme.palette?.accent)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
    }
}

struct MovieSearchDiscoveryCardWidth: ViewModifier {
    @ScaledMetric(relativeTo: .footnote) private var preferredWidth: CGFloat = 168

    func body(content: Content) -> some View {
        content.containerRelativeFrame(.horizontal, alignment: .leading) { width, _ in
            min(preferredWidth, max(44, width - 32))
        }
    }
}
