internal import SwiftUI

struct StatsDashboardCard<Content: View>: View {
    let title: String
    let systemImage: String?
    @ViewBuilder let content: () -> Content
    @StatsTheme private var statsTheme
    @EnvironmentObject private var displaySettings: DisplaySettings

    init(title: String, systemImage: String? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.systemImage = systemImage
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            HStack(alignment: .top, spacing: displaySettings.metrics.cardInnerSpacing) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.subheadline)
                        .foregroundStyle(statsTheme.palette?.accent ?? .secondary)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
            }
            content()
        }
        .padding(displaySettings.metrics.cardPadding + 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .statsCardSurface()
    }
}

struct StatsKPICard: View {
    let title: String
    let value: String
    let subtitle: String
    let systemImage: String
    @StatsTheme private var statsTheme
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Label(title, systemImage: systemImage)
                .font(.caption)
                .foregroundStyle(statsTheme.metadata)
            Text(value)
                .font(.title3.bold())
                .foregroundStyle(statsTheme.text)
                .monospacedDigit()
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(statsTheme.metadata)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(displaySettings.metrics.cardPadding)
        .background(statsTheme.palette == nil ? Color(.tertiarySystemGroupedBackground) : statsTheme.inset,
            in: RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius))
    }
}

private struct StatsCardSurface: ViewModifier {
    @StatsTheme private var statsTheme
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
        let colors = statsTheme
        let standardWidth: CGFloat = contrast == .increased ? 1.5 : (colors.plain ? 0.5 : 0)
        let line = colors.palette.map { palette in
            colors.increased ? palette.controlOutline : (colors.plain ? palette.separator : palette.decorativeLine)
        }
        content
            .foregroundStyle(colors.palette.map { AnyShapeStyle($0.text) } ?? AnyShapeStyle(.foreground))
            .background(colors.card, in: shape)
            .overlay {
                shape.strokeBorder(line ?? Color(.separator),
                    lineWidth: colors.palette == nil ? standardWidth : (colors.increased ? 2 : 1))
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
    }
}

extension View {
    func statsCardSurface() -> some View { modifier(StatsCardSurface()) }
}
