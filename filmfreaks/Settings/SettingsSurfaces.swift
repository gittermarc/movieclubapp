internal import SwiftUI

extension View {
    /// Keep the native List or Form. The scroll background and its rows are
    /// separate layers, including inside the compatibility sheet.
    func settingsSurface() -> some View {
        modifier(MovieDetailForm())
    }

    func settingsRow() -> some View {
        modifier(SettingsRowSurface())
    }
}

private struct SettingsRowSurface: ViewModifier {
    @MovieDetailTheme private var theme

    func body(content: Content) -> some View {
        content
            .listRowBackground(theme.listRow)
            .listRowSeparatorTint(theme.palette?.separator)
    }
}

/// Reuse the window's appearance. A single page hosted with just the store
/// still gets the local scheme and palette without requesting a new scheme.
struct SettingsAppearanceBoundary: ViewModifier {
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.movieClubAppearance) private var inherited

    func body(content: Content) -> some View {
        if inherited?.settings === display {
            content
        } else {
            content.modifier(MovieDetailAppearance())
        }
    }
}

struct SettingsSection<Rows: View>: View {
    let title: LocalizedStringKey
    let rows: Rows
    @MovieDetailTheme private var theme

    init(_ title: LocalizedStringKey, @ViewBuilder rows: () -> Rows) {
        self.title = title
        self.rows = rows()
    }

    var body: some View {
        Section {
            rows
        } header: {
            Text(title).foregroundStyle(theme.metadata)
        }
        .settingsRow()
    }
}

/// Title and value can each wrap, including long locale names and sync errors.
struct SettingsValueRow: View {
    let title: LocalizedStringKey
    let value: String
    var symbol: String? = nil
    @MovieDetailTheme private var theme
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        if size.isAccessibilitySize {
            stacked
        } else {
            ViewThatFits(in: .horizontal) {
                HStack {
                    heading.fixedSize()
                    Spacer(minLength: 8)
                    detail.fixedSize()
                }
                stacked
            }
        }
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 4) {
            heading
            detail
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var heading: some View {
        Group {
            if let symbol {
                Label(title, systemImage: symbol)
            } else {
                Text(title)
            }
        }
        .foregroundStyle(theme.text)
    }

    private var detail: some View {
        Text(verbatim: value).foregroundStyle(theme.metadata)
    }
}
