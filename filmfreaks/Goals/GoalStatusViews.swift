internal import SwiftUI

struct GoalsSyncBadge: View {
    @MovieDetailTheme private var theme
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        HStack(spacing: 8) {
            ProgressView()
            Text("Ziele werden synchronisiert")
                .font(.caption)
                .foregroundStyle(theme.text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .background(MovieRatingCardStyle.surface(.ultraThinMaterial,
            accessibility: accessibility, palette: theme.palette))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(radius: theme.palette == nil ? 4 : 0)
        .padding()
    }
}

struct GoalsLoadingView: View {
    @MovieDetailTheme private var theme

    var body: some View {
        ProgressView("Ziele werden geladen")
            .foregroundStyle(theme.text)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .modifier(MovieDetailForm())
    }
}

struct GoalUnavailableView: View {
    @MovieDetailTheme private var theme

    var body: some View {
        ContentUnavailableView("Ziel nicht mehr verfügbar", systemImage: "target")
            .foregroundStyle(theme.text, theme.metadata)
            .modifier(MovieDetailForm())
    }
}
