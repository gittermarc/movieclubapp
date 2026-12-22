internal import SwiftUI

struct AccentColorGridPicker: View {
    @MovieDetailTheme private var theme
    typealias Accent = DisplaySettings.AccentColorPreference
    @Binding var selection: Accent
    @Environment(\.self) private var environment
    @MovieDetailAccessibility private var access
    private let columns = [GridItem(.adaptive(minimum: 44), spacing: 8, alignment: .leading)]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack { heading }.fixedSize()
                VStack(alignment: .leading) { heading }
            }
            .accessibilityElement(children: .combine)

            LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
                ForEach(Accent.allCases) { option in
                    swatch(option)
                }
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder private var heading: some View {
        Text("Akzentfarbe").foregroundStyle(theme.text)
        Text(selection.label).foregroundStyle(theme.metadata)
    }

    private func swatch(_ option: Accent) -> some View {
        let pair = option.swatch(in: environment)
        let selected = option == selection
        return Button {
            selection = option
        } label: {
            ZStack {
                Circle().fill(pair.fill).frame(width: 34, height: 34)
                if selected || access.increasedContrast {
                    Circle().strokeBorder(theme.text, lineWidth: selected ? 3 : 1)
                }
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(pair.foreground)
                }
            }
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(option.label))
        .accessibilityValue(selected ? "Ausgewählt" : "Nicht ausgewählt")
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("appearance.accent.\(option.rawValue)")
    }
}
