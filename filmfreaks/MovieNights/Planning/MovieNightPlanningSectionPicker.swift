internal import SwiftUI

struct MovieNightPlanningSectionPicker: View {
    @Binding var selection: MovieNightPlanningSection
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction
    @ScaledMetric(relativeTo: .body) private var minimumSegmentWidth: CGFloat = 360

    var body: some View {
        Group {
            if textSize.isAccessibilitySize { sectionMenu }
            else {
                ViewThatFits(in: .horizontal) {
                    Picker("Bereich", selection: $selection) {
                        ForEach(MovieNightPlanningSection.allCases) { section in
                            Text(section.title).tag(section)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(minWidth: minimumSegmentWidth)
                    .accessibilityIdentifier("movieNight.planning.section")
                    wrappedButtons
                }
            }
        }
    }

    // This control stays pinned below the group and member header. Three
    // stacked large buttons can otherwise occupy the whole calendar viewport.
    private var sectionMenu: some View {
        Menu {
            ForEach(MovieNightPlanningSection.allCases) { section in
                Button { selection = section } label: {
                    if selection == section {
                        Label(section.title, systemImage: "checkmark")
                    } else {
                        Text(section.title)
                    }
                }
                .accessibilityAddTraits(selection == section ? .isSelected : [])
                .accessibilityIdentifier("movieNight.planning.\(section.rawValue)")
            }
        } label: {
            HStack(spacing: 8) {
                ViewThatFits(in: .horizontal) {
                    Text(selection.title).fixedSize()
                    Text("Menü").fixedSize()
                }
                Image(systemName: "chevron.up.chevron.down").accessibilityHidden(true)
            }
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.bordered)
        .tint(displaySettings.tintColor)
        .accessibilityLabel("Bereich wechseln")
        .accessibilityValue(selection.title)
        .accessibilityIdentifier("movieNight.planning.section")
    }

    private var wrappedButtons: some View {
        MovieNightWrappingLayout(spacing: displaySettings.metrics.chipContentSpacing, direction: direction) {
            ForEach(MovieNightPlanningSection.allCases) { section in
                Button { selection = section } label: {
                    Label(section.title, systemImage: selection == section ? "checkmark.circle.fill" : "circle")
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.bordered)
                .tint(displaySettings.tintColor)
                .accessibilityAddTraits(selection == section ? .isSelected : [])
                .accessibilityIdentifier("movieNight.planning.\(section.rawValue)")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Bereich")
        .accessibilityIdentifier("movieNight.planning.section")
    }
}
