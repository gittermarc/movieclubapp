internal import SwiftUI

/// Keeps a failed global navigation visible and recoverable inside the same
/// rating presentation. No second session or implicit rating save is created.
@MainActor
struct MovieRatingNavigationHandoffStatusView: View {
    @ObservedObject var coordinator: AppRatingHandoffCoordinator
    var onTransitionEnded: () -> Void = {}
    var onPendingChanged: (Bool) -> Void = { _ in }

    var body: some View {
        Group {
            if coordinator.isTransitioning {
                ProgressView("Entwurf wird gesichert")
                    .font(.callout)
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .background(.regularMaterial)
                    .accessibilityIdentifier("shell.rating.navigationCheckpoint")
            } else if coordinator.hasPendingRequest && coordinator.checkpointFailed {
                VStack(alignment: .leading, spacing: 8) {
                    // Identify the message itself. A stack identifier can also
                    // reach both buttons and hide their independent actions.
                    Text("Der Bewertungsentwurf bleibt geöffnet. Versuche die Navigation erneut, sobald der Entwurf gesichert werden kann.")
                        .font(.callout)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("shell.rating.navigationHeld")
                    HStack {
                        Button("Erneut versuchen") { coordinator.retry() }
                            .accessibilityIdentifier("shell.rating.retryNavigation")
                        Spacer()
                        Button("Hier bleiben") { coordinator.cancelPending() }
                            .accessibilityIdentifier("shell.rating.cancelNavigation")
                    }
                    .font(.callout.weight(.semibold))
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.regularMaterial)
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
}
