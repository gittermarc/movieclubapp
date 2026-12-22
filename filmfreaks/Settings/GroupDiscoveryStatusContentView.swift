internal import SwiftUI

/// Shared, read-only discovery status. This has no automatic refresh lifecycle.
struct GroupDiscoveryStatusContentView: View {
    @MovieDetailTheme private var theme
    let presentation: GroupDiscoveryPresentation
    let accessibilityPrefix: String
    let isRetrying: Bool
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Label(presentation.title, systemImage: presentation.systemImage)
                    .font(.headline)
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("\(accessibilityPrefix).status")
                if presentation.isLoading || isRetrying {
                    ProgressView()
                }
            }
            Text(presentation.detail)
                .font(.footnote)
                .foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(presentation.scopeDetails, id: \.self) { detail in
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ForEach(Array(presentation.problems.enumerated()), id: \.offset) { index, problem in
                Text(problem)
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    .accessibilityIdentifier("\(accessibilityPrefix).problem.\(index)")
            }

            Button(action: onRetry) {
                Label("Gruppen erneut prüfen", systemImage: "arrow.clockwise.icloud")
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: 44)
            }
            .appearanceSecondaryAction()
            .disabled(presentation.isLoading || isRetrying)
            .accessibilityIdentifier("\(accessibilityPrefix).retry")
        }
    }
}
