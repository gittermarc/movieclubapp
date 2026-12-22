internal import SwiftUI

/// The first page and a failed continuation share the same recovery affordance.
/// The host decides whether to restart the search or keep the current page.
struct MovieSearchFailureView: View {
    let message: String
    let retry: () -> Void
    @EnvironmentObject private var display: DisplaySettings
    @MovieSearchTheme private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: display.metrics.cardInnerSpacing) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "exclamationmark.circle")
                    .foregroundStyle(theme.text)
                    .accessibilityHidden(true)
                Text(message)
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("discover.search.error")
            }
            Button(action: retry) {
                Label("Erneut versuchen", systemImage: "arrow.clockwise")
                    .font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .appearancePrimaryAction(display)
            .accessibilityIdentifier("discover.search.retry")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(MovieSearchSurface())
    }
}
