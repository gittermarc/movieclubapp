internal import SwiftUI

struct MovieNightCompletionFormView: View {
    @ObservedObject var model: MovieNightCompletionFormModel
    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var userStore: UserStore
    @EnvironmentObject private var movieNightStore: MovieNightStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @State private var showsDiscardConfirmation = false
    let onClose: () -> Void
    let onSuccess: (MovieNightCompletionOutcome) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Abend abschließen").font(.title2.weight(.semibold)).accessibilityAddTraits(.isHeader)
                MovieNightCompletionFieldsView(model: model)
                if let issue = model.selectionIssue { feedback(issue) }
                if let message = model.message { feedback(message) }
                if model.requiresContinuation {
                    Text("Der angenommene Auftrag bleibt gespeichert. Schließen nimmt bereits gesicherte Schritte nicht zurück.")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
            .appSectionReadableWidth()
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .bottom, spacing: 0) { actions }
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(model.requiresContinuation ? "Schließen" : "Abbrechen", action: requestClose)
                    .disabled(model.isCommitting)
                    .accessibilityIdentifier("movieNight.completion.cancel")
            }
        }
        .interactiveDismissDisabled(model.isCommitting || model.hasChanges || model.requiresContinuation)
        .background(MovieNightDismissalGuard(blocked: model.isCommitting || model.hasChanges || model.requiresContinuation,
            onAttempt: requestClose))
        .confirmationDialog(model.requiresContinuation ? "Später fortsetzen?" : "Eingaben verwerfen?",
            isPresented: $showsDiscardConfirmation, titleVisibility: .visible) {
                Button(model.requiresContinuation ? "Schließen und später fortsetzen" : "Eingaben verwerfen", role: .destructive, action: onClose)
                Button("Weiter bearbeiten", role: .cancel) {}
            } message: {
                Text(model.requiresContinuation ? "Ein möglicherweise angenommener Vorgang bleibt erhalten. Fortsetzen prüft dieselbe Vorgangs-ID."
                    : "Die bisherigen Eingaben wurden noch nicht übernommen.")
            }
        .fontDesign(displaySettings.preferredFontDesign)
        .tint(displaySettings.tintColor)
        .accessibilityIdentifier("movieNight.completion.form")
    }

    private var actions: some View {
        Button {
            Task {
                await model.confirm()
                if let result = model.result, result.isLocallyComplete,
                   model.identity.isCurrent, !model.invalidated { onSuccess(result) }
            }
        } label: {
            VStack(spacing: 6) {
                if model.isCommitting { ProgressView().accessibilityLabel("Abschluss wird gesichert") }
                Text(model.isCommitting ? "Wird gesichert" : (model.requiresContinuation ? "Abschluss fortsetzen" : "Abschluss bestätigen"))
                    .font(.headline).multilineTextAlignment(.center)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.borderedProminent)
        .disabled(!model.canConfirm)
        .accessibilityIdentifier("movieNight.completion.confirm")
        .padding(.horizontal, 16).padding(.vertical, 8)
        .movieNightBarSurface()
    }

    private func feedback(_ text: String) -> some View {
        Text(text).font(.callout).fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("movieNight.completion.feedback")
    }

    private func requestClose() {
        guard !model.isCommitting else { return }
        if model.hasChanges || model.requiresContinuation { showsDiscardConfirmation = true }
        else { onClose() }
    }
}
