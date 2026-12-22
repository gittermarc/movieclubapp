internal import SwiftUI

/// Keep the native progress value. A checkmark and text identify a reached
/// target even when the same tint is used throughout the dashboard.
struct GoalProgressView: View {
    let value: Double
    let explicitTarget: Bool
    @MovieDetailTheme private var theme

    var isReached: Bool { explicitTarget && value >= 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let palette = theme.palette {
                ProgressView(value: value)
                    .progressViewStyle(GoalTrackStyle(palette: palette))
                    .accessibilityLabel("Zielfortschritt")
                    .accessibilityValue(Text(value, format: .percent.precision(.fractionLength(1))))
                if isReached {
                    Label("Ziel erreicht", systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                ProgressView(value: value)
            }
        }
    }
}

private struct GoalTrackStyle: ProgressViewStyle {
    let palette: AppearancePalette

    func makeBody(configuration: Configuration) -> some View {
        let fraction = CGFloat(configuration.fractionCompleted ?? 0)
        Capsule()
            .fill(palette.inset)
            .overlay {
                GeometryReader { proxy in
                    Rectangle()
                        .fill(palette.accent)
                        .frame(width: proxy.size.width * fraction)
                }
                .clipShape(Capsule())
            }
            .overlay {
                Capsule().strokeBorder(palette.controlOutline,
                    lineWidth: palette.accessibility.increasedContrast ? 2 : 1)
            }
            .frame(height: 10)
    }
}
