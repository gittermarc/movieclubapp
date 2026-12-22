internal import SwiftUI

/// The strip already highlighted the winning poster on standard surfaces.
/// Apply the same cue to the quiet stage and result on cinema surfaces.
struct MovieRouletteWinnerOutline: View {
    @MovieNightTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    var showOnStandard = false

    var body: some View {
        if theme.palette != nil || showOnStandard {
            let usual = theme.highContrast ? Color.primary : displaySettings.tintColor
            RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius, style: .continuous)
                .strokeBorder(theme.palette?.controlOutline ?? usual,
                              lineWidth: theme.highContrast && theme.palette != nil ? 3 : 2)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}
