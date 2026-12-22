internal import SwiftUI

/// Shared by the planning hub, detail sheets and editors.
private struct MovieNightSurface: ViewModifier {
    enum Role: Equatable { case card, inset, bar }
    let role: Role
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility
    var reader = AppearancePaletteReader()

    func body(content: Content) -> some View {
        let radius = role == .bar ? 0 : (role == .inset
            ? displaySettings.pillCornerRadius : displaySettings.cardCornerRadius)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let palette = reader.customPalette(for: displaySettings)?.shellSurface
        let strong = accessibility.increasedContrast
        let standard = strong ? Color.primary.opacity(0.55) : Color(.separator).opacity(0.45)
        let edge = strong ? palette?.controlOutline : (role == .inset ? palette?.separator : palette?.decorativeLine)
        content
            .foregroundStyle(palette.map { AnyShapeStyle($0.text) } ?? AnyShapeStyle(.foreground))
            .background {
                if let palette {
                    switch role {
                    case .card: shape.fill(palette.card)
                    case .inset: shape.fill(palette.inset)
                    case .bar: shape.fill(palette.header)
                    }
                } else if accessibility.reduceTransparency || displaySettings.cardStyle == .plain {
                    shape.fill(role == .bar ? Color(.systemBackground) : Color(.secondarySystemGroupedBackground))
                } else if role == .bar {
                    shape.fill(.bar)
                } else if role == .inset {
                    shape.fill(.ultraThinMaterial)
                } else {
                    shape.fill(.thinMaterial)
                }
            }
            .overlay {
                shape.strokeBorder(edge ?? standard, lineWidth: strong ? 1.5 : (palette == nil ? 0.5 : 1))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }
}

extension View {
    func movieNightCardSurface() -> some View { modifier(MovieNightSurface(role: .card)) }
    func movieNightInsetSurface() -> some View { modifier(MovieNightSurface(role: .inset)) }
    func movieNightBarSurface() -> some View { modifier(MovieNightSurface(role: .bar)) }
}
