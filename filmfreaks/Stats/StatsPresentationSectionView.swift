internal import SwiftUI

struct StatsPresentationSectionView<Content: View>: View {
    let section: StatsPresentationSection
    @Binding var isExpanded: Bool
    @ViewBuilder let content: () -> Content
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            StatsSectionHeaderView(section: section, isExpanded: isExpanded) {
                isExpanded.toggle()
            }
            .statsCardSurface()
            if isExpanded {
                content()
            }
        }
    }
}
