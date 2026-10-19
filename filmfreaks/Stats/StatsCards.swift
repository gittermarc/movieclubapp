internal import SwiftUI

struct StatsDashboardCard<Content: View>: View {
    let title: String
    let systemImage: String?
    @ViewBuilder let content: () -> Content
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
                        .foregroundStyle(.secondary)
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
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Label(title, systemImage: systemImage)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.bold())
                .monospacedDigit()
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(displaySettings.metrics.cardPadding)
        .background(Color(.tertiarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius))
    }
}

private struct StatsCardSurface: ViewModifier {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
        content
            .background(displaySettings.cardStyle == .cards
                ? Color(.secondarySystemGroupedBackground) : Color(.systemBackground), in: shape)
            .overlay {
                shape.strokeBorder(Color(.separator),
                    lineWidth: contrast == .increased ? 1.5 : (displaySettings.cardStyle == .plain ? 0.5 : 0))
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
    }
}

extension View {
    func statsCardSurface() -> some View { modifier(StatsCardSurface()) }
}
