internal import SwiftUI

struct GoalEditorSection<Rows: View>: View {
    let title: String
    let rows: Rows
    @MovieDetailTheme private var theme

    init(_ title: String, @ViewBuilder rows: () -> Rows) {
        self.title = title
        self.rows = rows()
    }

    var body: some View {
        Section {
            rows
        } header: {
            Text(title).foregroundStyle(theme.metadata)
        }
        .listRowBackground(theme.listRow)
        .listRowSeparatorTint(theme.palette?.separator)
    }
}

struct GoalEditorSearchField: View {
    let title: String
    @Binding var query: String
    @MovieDetailTheme private var theme
    @Environment(\.movieClubAppearance) private var appearance

    var body: some View {
        let palette = theme.palette
        let prompt: Text? = palette.map { Text(title).foregroundStyle($0.metadata) }
        let shape = RoundedRectangle(cornerRadius: appearance?.settings.pillCornerRadius ?? 10, style: .continuous)
        TextField(title, text: $query, prompt: prompt)
            .foregroundStyle(theme.text)
            .padding(.horizontal, palette == nil ? 0 : 10)
            .frame(minHeight: 44)
            .background(palette?.inset ?? .clear, in: shape)
            .overlay {
                if let palette {
                    shape.strokeBorder(palette.controlOutline, lineWidth: palette.accessibility.increasedContrast ? 2 : 1)
                        .allowsHitTesting(false)
                }
            }
    }
}

struct GoalEditorPortrait: View {
    let path: String?
    let size: CGFloat
    @MovieDetailTheme private var theme

    var body: some View {
        Group {
            if let path, let url = URL(string: "https://image.tmdb.org/t/p/w185\(path)") {
                CachedAsyncImage(url: url) { phase in
                    switch phase {
                    case .empty: placeholder.overlay { ProgressView() }
                    case .success(let image): image.resizable().scaledToFill()
                    case .failure: fallback
                    @unknown default: placeholder
                    }
                }
            } else {
                fallback
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .accessibilityHidden(true)
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: 8).fill(theme.palette?.inset ?? Color.gray.opacity(0.15))
    }

    private var fallback: some View {
        placeholder.overlay { Image(systemName: "person.fill").foregroundStyle(theme.metadata) }
    }
}
