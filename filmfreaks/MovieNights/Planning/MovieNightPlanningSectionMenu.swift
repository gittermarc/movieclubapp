internal import SwiftUI

/// A standalone sheet has no pinned group/member header. In a short
/// shell window with accessibility text, share the height of that header.
enum MovieNightPlanningSectionPlacement: Equatable {
    case inset
    case besideContext

    init(heightClass: UserInterfaceSizeClass?, textSize: DynamicTypeSize, hasContext: Bool) {
        self = hasContext && heightClass == .compact && textSize.isAccessibilitySize
            ? .besideContext : .inset
    }
}

struct MovieNightPlanningContextMenu: View {
    @Binding var selection: MovieNightPlanningSection

    var body: some View {
        MovieNightPlanningSectionMenu(selection: $selection, iconOnly: true)
            .buttonStyle(.plain)
            .fixedSize()
            .padding(.trailing, 8)
    }
}

struct MovieNightPlanningSectionMenu: View {
    @MovieNightTheme private var theme
    @Binding var selection: MovieNightPlanningSection
    let iconOnly: Bool

    var body: some View {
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
            if iconOnly {
                Image(systemName: "square.grid.2x2")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 26, height: 26)
                    .foregroundStyle(.tint)
                    .frame(width: 52, height: 52)
                    .background(theme.palette.map { AnyShapeStyle($0.softAccent) } ?? AnyShapeStyle(.quaternary),
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .contentShape(Rectangle())
            } else {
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
        }
        .accessibilityLabel("Bereich wechseln")
        .accessibilityValue(selection.title)
        .accessibilityIdentifier("movieNight.planning.section")
    }
}
