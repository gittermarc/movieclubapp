internal import SwiftUI

struct ClubHomeNightTitle: View {
    let title: String
    @ClubHomeTheme private var colors
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        if let palette = colors.palette, !size.isAccessibilitySize {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 0) {
                    heading.fixedSize()
                    Spacer(minLength: 10)
                    AppearancePresetOrnament(style: palette.style, color: palette.ornament)
                }
                heading
            }
        } else {
            heading
        }
    }

    private var heading: some View {
        Text(title)
            .font(.title2.bold())
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("shell.club.night-heading")
    }
}

struct ClubHomeNightStatus: View {
    let title: String
    @EnvironmentObject private var display: DisplaySettings
    @ClubHomeTheme private var colors

    var body: some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(colors.status.foreground)
            .padding(.horizontal, colors.palette == nil ? 9 : 10)
            .padding(.vertical, colors.palette == nil ? 5 : 6)
            .background(colors.status.fill, in: RoundedRectangle(
                cornerRadius: display.pillCornerRadius, style: .continuous
            ))
    }
}
