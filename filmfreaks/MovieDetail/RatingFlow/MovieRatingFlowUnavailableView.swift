internal import SwiftUI

struct MovieRatingFlowUnavailableView: View {
    @MovieDetailTheme private var theme
    @ObservedObject var session: MovieRatingFlowSession
    var isNavigationTransitioning: Bool = false
    var isNavigationHeld: Bool = false
    var onClose: (() async -> Bool)? = nil
    @Environment(\.dismiss) private var dismiss
    @State private var isClosing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ContentUnavailableView(
                        session.resumeUnavailableMessage == nil ? "Film nicht mehr verfügbar"
                            : (session.request.continuationID == nil ? "Entwurf nicht mehr verfügbar" : "Bewertungsdurchlauf nicht mehr verfügbar"),
                        systemImage: "film",
                        description: Text(session.resumeUnavailableMessage ?? "Ein vorhandener Bewertungsentwurf bleibt lokal erhalten.")
                    )
                    .foregroundStyle(theme.text, theme.metadata)
                    .accessibilityIdentifier("rating.editor.unavailable")
                    if session.resumeUnavailableMessage == nil {
                        MovieRatingDraftStatusView(editor: session.editor)
                    }
                    if let text = session.feedbackText {
                        Text(text).font(.caption).foregroundStyle(theme.metadata)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding()
            }
            .background {
                if let palette = theme.palette {
                    palette.canvas.ignoresSafeArea().allowsHitTesting(false)
                }
            }
            .modifier(MovieDetailBar())
            .navigationTitle("Bewertungen")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen") {
                        isClosing = true
                        Task {
                            let saved: Bool
                            if let onClose { saved = await onClose() }
                            else { saved = await session.close() }
                            isClosing = false
                            if saved { dismiss() }
                        }
                    }
                    .disabled(isClosing || isNavigationTransitioning)
                    .accessibilityIdentifier("rating.editor.close")
                }
            }
        }
        .presentationDetents([.medium, .large])
        .interactiveDismissDisabled(isClosing || isNavigationTransitioning || isNavigationHeld)
    }
}
