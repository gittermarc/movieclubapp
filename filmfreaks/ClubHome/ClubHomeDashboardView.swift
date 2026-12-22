internal import SwiftUI

/// Four permanent presentation slots; resizing never replaces their feature roots.
struct ClubHomeDashboardView: View {
    let snapshot: ClubHomeSnapshot
    let onMembers: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ClubHomeTheme private var colors
    @ScaledMetric(relativeTo: .body) private var nightMinimum: CGFloat = 380
    @ScaledMetric(relativeTo: .body) private var personalMinimum: CGFloat = 320
    @ScaledMetric(relativeTo: .body) private var activityMinimum: CGFloat = 360
    @ScaledMetric(relativeTo: .body) private var yearMinimum: CGFloat = 280

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) {
            ClubHomeAdaptivePair(leadingMinimumWidth: nightMinimum,
                trailingMinimumWidth: personalMinimum, spacing: spacing) {
                ClubHomeNextMovieNightView(snapshot: snapshot)
                    .accessibilityElement(children: .contain)
                    .clubHomeLayoutTestProbe("night")
            } trailing: {
                ClubHomePersonalTasksView(snapshot: snapshot, onMembers: onMembers)
                    .accessibilityElement(children: .contain)
                    .clubHomeLayoutTestProbe("personal")
            }
            ClubHomeAdaptivePair(leadingMinimumWidth: activityMinimum,
                trailingMinimumWidth: yearMinimum, spacing: spacing) {
                ClubHomeActivityPreviewView(snapshot: snapshot)
                    .accessibilityElement(children: .contain)
                    .clubHomeLayoutTestProbe("activity")
            } trailing: {
                ClubHomeProgressView(snapshot: snapshot)
                    .accessibilityElement(children: .contain)
                    .clubHomeLayoutTestProbe("year")
            }
        }
        .foregroundStyle(colors.text)
        .tint(colors.accent)
        .coordinateSpace(name: "club.dashboard")
        .clubHomeLayoutTestProbe("dashboard")
    }

    private var spacing: CGFloat { displaySettings.metrics.rowPadding * 2 }
}
