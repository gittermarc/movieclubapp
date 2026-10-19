internal import SwiftUI

struct MovieSearchSurface: ViewModifier {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    func body(content: Content) -> some View {
        content
            .padding(displaySettings.metrics.cardPadding)
            .background {
                RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
                    .fill(displaySettings.cardStyle == .plain ? Color.clear : Color(.secondarySystemBackground))
            }
            .overlay {
                if accessibility.increasedContrast {
                    RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
                        .strokeBorder(Color.primary, lineWidth: 1.5)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .fontDesign(displaySettings.preferredFontDesign)
    }
}

struct MovieSearchLoadingIndicator: View {
    let title: String
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        Group {
            if accessibility.reduceMotion {
                Image(systemName: "hourglass")
            } else {
                ProgressView()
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
