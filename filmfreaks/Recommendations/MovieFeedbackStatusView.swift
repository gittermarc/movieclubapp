internal import SwiftUI

/// Outside the optional shelf. A confirmed last removal is still reversible
/// with no timeout, including when VoiceOver needs to find a new focus.
struct MovieFeedbackStatusView: View {
    @ObservedObject var store: MovieFeedbackStore
    @ObservedObject var actions: MovieFeedbackActions
    let writeContext: MovieRatingWriteContext
    let origin: MovieFeedbackActions.Origin
    let isCurrent: @MainActor () -> Bool
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieSearchTheme private var theme
    @AccessibilityFocusState private var actionFocused: Bool

    var body: some View {
        let visibility = store.visibility(for: writeContext)
        VStack(spacing: 0) {
            if let failure = actions.failure, failure.origin == origin, visibility.context == failure.context {
                action("Änderung fehlgeschlagen. Erneut versuchen", icon: "arrow.clockwise",
                       id: "recommendations.retry", hint: failure.error.localizedDescription) {
                    if isCurrent() { actions.retry(failure, in: store) }
                }
            } else if let receipt = actions.receipt, receipt.origin == origin, visibility.context == receipt.context,
                      store.entries.contains(receipt.entry) {
                action("Ausgeblendet · Rückgängig", icon: "arrow.uturn.backward",
                       id: "recommendations.undo",
                       hint: "„\(receipt.entry.title ?? "Film \(receipt.entry.movieID)")“ wieder einblenden.") {
                    actions.undo(receipt, in: store, isCurrent: isCurrent)
                }
                .id(receipt.entry.changeID)
            } else if !visibility.isReady || (visibility.context != nil && store.state.error != nil) {
                if let error = store.state.error, let context = visibility.context {
                    let label = visibility.isReady ? "Ausblendungen prüfen · Neu laden" : "Lesefehler · Ausblendungen neu laden"
                    action(label, icon: "arrow.clockwise",
                           id: "recommendations.reload", hint: error.localizedDescription) {
                        guard isCurrent(), store.context == context else { return }
                        Task { await store.load(context: context) }
                    }
                } else if let error = store.state.error {
                    Text(error.localizedDescription).font(.footnote)
                        .foregroundStyle(theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal)
                } else {
                    ProgressView("Ausblendungen werden geladen").font(.footnote)
                        .foregroundStyle(theme.text)
                        .tint(theme.palette?.accent ?? displaySettings.tintColor)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
            }
        }
        .onChange(of: store.state.revision) { _, _ in actions.reconcile(with: store) }
        .onChange(of: origin) { _, _ in actions.discardRetry() }
        .onDisappear { actions.discardRetry() }
    }

    private func action(_ text: String, icon: String, id: String, hint: String,
                        perform: @escaping @MainActor () -> Void) -> some View {
        Button {
            perform()
        } label: {
            Label(text, systemImage: icon)
                .font(.footnote.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
                .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
                .searchControl(displaySettings, standard: displaySettings.tintColor.opacity(0.1),
                               ink: AnyShapeStyle(Color.primary))
        }
        .buttonStyle(.plain)
        .disabled(actions.busy)
        .accessibilityLabel(Text(text + ". " + hint))
        .accessibilityIdentifier(id)
        .recommendationFootprint(id == "recommendations.retry" ? .retry : (id == "recommendations.reload" ? .reload : .undo))
        .accessibilityFocused($actionFocused)
        .onAppear { actionFocused = true }
        .padding(.horizontal)
    }
}
