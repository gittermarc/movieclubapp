internal import SwiftUI

struct MovieNightPlanningSectionPicker: View {
    @Binding var selection: MovieNightPlanningSection
    @MovieNightTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction
    @ScaledMetric(relativeTo: .body) private var minimumSegmentWidth: CGFloat = 360

    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                MovieNightPlanningSectionMenu(selection: $selection, iconOnly: false)
                    .buttonStyle(.bordered)
                    .tint(theme.palette?.accent ?? displaySettings.tintColor)
            }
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

    private var wrappedButtons: some View {
        MovieNightWrappingLayout(spacing: displaySettings.metrics.chipContentSpacing, direction: direction) {
            ForEach(MovieNightPlanningSection.allCases) { section in
                Button { selection = section } label: {
                    Label(section.title, systemImage: selection == section ? "checkmark.circle.fill" : "circle")
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(minHeight: 44)
                }
                .movieNightChoiceButton(selection == section, standardTint: displaySettings.tintColor)
                .accessibilityAddTraits(selection == section ? .isSelected : [])
                .accessibilityIdentifier("movieNight.planning.\(section.rawValue)")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Bereich")
        .accessibilityIdentifier("movieNight.planning.section")
    }
}
