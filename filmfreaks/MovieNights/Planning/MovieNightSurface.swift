internal import SwiftUI

/// Shared only by the calendar and roulette surfaces touched in this PR.
private struct MovieNightSurface: ViewModifier {
    enum Role: Equatable { case card, inset, bar }
    let role: Role
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    func body(content: Content) -> some View {
        let radius = role == .bar ? 0 : (role == .inset
            ? displaySettings.pillCornerRadius : displaySettings.cardCornerRadius)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background {
                if accessibility.reduceTransparency || displaySettings.cardStyle == .plain {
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
                shape.strokeBorder(accessibility.increasedContrast
                    ? Color.primary.opacity(0.55) : Color(.separator).opacity(0.45),
                    lineWidth: accessibility.increasedContrast ? 1.5 : 0.5)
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
