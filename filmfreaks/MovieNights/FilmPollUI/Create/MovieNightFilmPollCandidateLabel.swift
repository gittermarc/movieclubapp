internal import SwiftUI

/// Read only the offered state. Filtering, toggling and the disabled gate
/// stay in the picker, including rows hidden by a later filter change.
struct MovieNightFilmPollCandidateLabel: View {
    let row: MovieNightFilmPollCandidateRow
    let selected: Bool
    @MovieNightTheme private var theme
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.isEnabled) private var enabled

    var body: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        let ink = theme.choice(selected: selected, enabled: enabled).foreground
        let detail = selected && theme.palette != nil ? ink : theme.metadata
        layout {
            GoalPosterTileView(posterURL: row.ref.posterURL, size: .init(width: 40, height: 60), cornerRadius: 10)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(row.ref.title).font(.body.weight(.semibold))
                Text(row.ref.year).font(.footnote).foregroundStyle(detail)
                if let reason = row.unavailableReason {
                    Text(reason).font(.callout).foregroundStyle(detail)
                }
                if selected { Text("Ausgewählt").font(.caption.bold()) }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
        .padding(theme.palette == nil ? 0 : 10)
        .movieNightSelection(selected)
        .contentShape(Rectangle())
    }
}
