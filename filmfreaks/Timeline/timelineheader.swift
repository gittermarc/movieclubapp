internal import SwiftUI

struct TimelineHeaderView: View {
    @MovieDetailTheme private var theme
    let groupName: String?
    @Binding var filterMode: TimelineFilterMode
    @Binding var selectedRange: TimelineTimeRange
    @Binding var selectedYear: Int
    let availableYears: [Int]
    let movieCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Group {
                if let groupName, !groupName.isEmpty {
                    Text("Für „\(groupName)“")
                } else {
                    Text("Für deine aktuelle Gruppe")
                }
            }
            .font(.footnote)
            .foregroundStyle(theme.metadata)
            .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 8) {
                Text("Ansicht")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)

                Picker("Ansicht", selection: $filterMode) {
                    ForEach(TimelineFilterMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                Text(filterMode == .year ? "Jahr" : "Zeitraum")
                    .font(.subheadline)
                    .foregroundStyle(theme.text)

                if filterMode == .year {
                    choices {
                        ForEach(availableYears, id: \.self) { year in
                            choice(String(year), selected: selectedYear == year, font: .subheadline) {
                                selectedYear = year
                            }
                        }
                    }
                } else {
                    choices {
                        ForEach(TimelineTimeRange.allCases) { range in
                            choice(range.rawValue, selected: selectedRange == range, font: .caption) {
                                selectedRange = range
                            }
                        }
                    }
                }

                Text("\(movieCount) Filme")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
            }
            .padding(12)
            .modifier(MovieDetailSurface())
        }
    }

    private func choices<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8, content: content)
        }
    }

    private func choice(_ title: String, selected: Bool, font: Font,
                        action: @escaping () -> Void) -> some View {
        let palette = theme.palette
        let pair = selected
            ? palette?.selection ?? AppearanceColorPair(fill: Color.accentColor.opacity(0.2), foreground: .accentColor)
            : AppearanceColorPair(fill: palette?.inset ?? Color.gray.opacity(0.15), foreground: theme.text)
        let outline = selected ? palette?.controlOutline ?? .accentColor : palette?.separator ?? .clear
        return Button(action: action) {
            HStack(spacing: 4) {
                if palette != nil {
                    Image(systemName: "checkmark")
                        .opacity(selected ? 1 : 0)
                        .accessibilityHidden(true)
                }
                Text(title)
            }
            .font(font)
            .foregroundStyle(pair.foreground)
            .fixedSize()
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(pair.fill, in: Capsule())
            .overlay {
                Capsule().strokeBorder(outline, lineWidth: palette?.accessibility.increasedContrast == true ? 2 : 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
