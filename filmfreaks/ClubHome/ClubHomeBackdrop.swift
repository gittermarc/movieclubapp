internal import SwiftUI

/// The highlight belongs to the stage, behind the scroll view. Its endpoints
/// are both tested palette surfaces. Native navigation remains shell-owned.
struct ClubHomeBackdrop: View {
    let colors: ClubHomeColors

    var body: some View {
        colors.canvas
            .overlay {
                if let header = colors.stageHighlight {
                    LinearGradient(colors: [header, colors.canvas],
                                   startPoint: .topLeading, endPoint: .center)
                }
            }
            .ignoresSafeArea()
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

struct ClubHomeDivider: View {
    @ClubHomeTheme private var colors

    var body: some View {
        if let palette = colors.palette {
            Rectangle().fill(palette.separator)
                .frame(height: colors.access.increasedContrast ? 2 : 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        } else {
            Divider()
        }
    }
}
