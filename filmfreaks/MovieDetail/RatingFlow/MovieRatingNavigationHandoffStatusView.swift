internal import SwiftUI

/// Keeps a failed global navigation visible and recoverable inside the same
/// rating presentation. No second session or implicit rating save is created.
@MainActor
struct MovieRatingNavigationHandoffStatusView: View {
    @MovieDetailTheme private var theme
    @Environment(\.dynamicTypeSize) private var textSize
    @ObservedObject var coordinator: AppRatingHandoffCoordinator
    var onTransitionEnded: () -> Void = {}
    var onPendingChanged: (Bool) -> Void = { _ in }

    var body: some View {
        Group {
            if coordinator.isTransitioning {
                ProgressView("Entwurf wird gesichert")
                    .font(.callout)
                    .foregroundStyle(theme.text)
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .modifier(MovieRatingBarSurface(material: .regular, edge: .bottom))
                    .accessibilityIdentifier("shell.rating.navigationCheckpoint")
            } else if coordinator.hasPendingRequest && coordinator.checkpointFailed {
                VStack(alignment: .leading, spacing: 8) {
                    // Identify the message itself. A stack identifier can also
                    // reach both buttons and hide their independent actions.
                    let message = "Der Bewertungsentwurf bleibt geöffnet. Versuche die Navigation erneut, sobald der Entwurf gesichert werden kann."
                    Text(textSize.isAccessibilitySize ? "Entwurf noch nicht gesichert" : message)
                        .font(textSize.isAccessibilitySize ? .caption : .callout)
                        .foregroundStyle(theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(message)
                        .accessibilityIdentifier("shell.rating.navigationHeld")
                    HStack(spacing: 12) {
                        action("Erneut versuchen", short: "Erneut", icon: "arrow.clockwise") {
                            coordinator.retry()
                        }
                        .accessibilityIdentifier("shell.rating.retryNavigation")
                        Spacer(minLength: 0)
                        action("Hier bleiben", short: "Bleiben", icon: "xmark.circle") {
                            coordinator.cancelPending()
                        }
                        .accessibilityIdentifier("shell.rating.cancelNavigation")
                    }
                    .font(.callout.weight(.semibold))
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .modifier(MovieRatingBarSurface(material: .regular, edge: .bottom))
                .accessibilityElement(children: .contain)
            }
        }
        .onChange(of: coordinator.isTransitioning) { _, isTransitioning in
            if !isTransitioning { onTransitionEnded() }
        }
        .onAppear { onPendingChanged(coordinator.hasPendingRequest) }
        .onChange(of: coordinator.hasPendingRequest) { _, hasPendingRequest in
            onPendingChanged(hasPendingRequest)
        }
    }

    private func action(_ title: String, short: String, icon: String, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            ViewThatFits(in: .horizontal) {
                Text(title).fixedSize()
                Text(short).fixedSize()
                Image(systemName: icon)
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .foregroundStyle(theme.palette.map { AnyShapeStyle($0.accent) } ?? AnyShapeStyle(.tint))
        .accessibilityLabel(title)
    }
}
